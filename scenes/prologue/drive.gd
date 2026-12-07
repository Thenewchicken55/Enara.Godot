extends ChapterBase
## Prologue, part 1: the night drive. An on-rails first-person cutscene along
## a winding, climbing mountain road — dashboard, headlights, metal music, a
## sign for the camp, a deer, a hard swerve... and a tree that doesn't move.

const DRIVE_SPEED := 19.0
const BASE_CAM_POS := Vector3(-0.38, 1.15, 0.25)

## The road centerline: lateral swings and elevation climbs/drops make this a
## mountain road, not a straight highway. The crash happens at the last point.
const ROUTE_POINTS: Array[Vector3] = [
	Vector3(0.0, 0.0, 20.0),
	Vector3(2.2, 0.35, -10.0),
	Vector3(5.4, 1.05, -42.0),
	Vector3(3.2, 1.95, -76.0),
	Vector3(-2.6, 1.35, -109.0),
	Vector3(-6.4, 2.25, -143.0),
	Vector3(-4.6, 3.05, -177.0),
	Vector3(-0.4, 2.05, -207.0),
	Vector3(3.6, 1.05, -233.0),
	Vector3(5.6, 0.3, -256.0),
]
const SWERVE_TARGET_1 := -3.0
const SWERVE_TARGET_2 := -4.6

var rig: Node3D
var cam: Camera3D
var _deer_spawned := false
var _crashing := false
var _deer: Node3D

var _cum_dist: Array[float] = []
var _crash_dist := 0.0
var _traveled := 0.0
var _bump_time := 0.0
var _current_yaw := 0.0
var _current_pitch := 0.0
var _swerve_offset := 0.0
var _swerve_yaw_kick := 0.0


func _ready() -> void:
	SceneRouter.cutscene_mode = true
	SceneRouter.force_black()
	_build_route_distances()

	rig = Node3D.new()
	add_child(rig)
	rig.position = ROUTE_POINTS[0]

	cam = Camera3D.new()
	cam.position = BASE_CAM_POS
	cam.fov = 72.0
	cam.current = true
	rig.add_child(cam)

	_build_world()
	_build_dashboard()
	_run()


func _build_route_distances() -> void:
	_cum_dist = [0.0]
	for i in range(1, ROUTE_POINTS.size()):
		_cum_dist.append(_cum_dist[i - 1] + ROUTE_POINTS[i - 1].distance_to(ROUTE_POINTS[i]))
	_crash_dist = _cum_dist[_cum_dist.size() - 1]


## Position, yaw, and pitch of the road centerline at `dist` meters traveled.
## `dist` may exceed the route's own length — it keeps extrapolating along the
## final segment's direction, which lets decoration (trees, the crash tree)
## sit believably beyond the last defined waypoint.
func _sample_route(dist: float) -> Dictionary:
	var last := ROUTE_POINTS.size() - 1
	if dist >= _crash_dist:
		var dir := (ROUTE_POINTS[last] - ROUTE_POINTS[last - 1]).normalized()
		var pos := ROUTE_POINTS[last] + dir * (dist - _crash_dist)
		return {"pos": pos, "yaw": atan2(-dir.x, -dir.z), "pitch": -asin(clampf(dir.y, -1.0, 1.0)) * 0.3}
	var i := 0
	while i < last - 1 and _cum_dist[i + 1] < dist:
		i += 1
	var seg_len := _cum_dist[i + 1] - _cum_dist[i]
	var t := 0.0 if seg_len <= 0.0001 else clampf((dist - _cum_dist[i]) / seg_len, 0.0, 1.0)
	var dir := (ROUTE_POINTS[i + 1] - ROUTE_POINTS[i]).normalized()
	var pos := ROUTE_POINTS[i].lerp(ROUTE_POINTS[i + 1], t)
	return {"pos": pos, "yaw": atan2(-dir.x, -dir.z), "pitch": -asin(clampf(dir.y, -1.0, 1.0)) * 0.3}


func _build_world() -> void:
	ForestBuilder.night_environment(self, 0.028, 0.2)
	ForestBuilder.moonlight(self, 0.3)
	ForestBuilder.ground(self)
	_build_road()
	_scatter_trees_along_route()
	ForestBuilder.sign_post(self, _sample_route(60.0)["pos"] + Vector3(4.2, 0, 0), -12.0, "CAMP   2 MI")
	_build_crash_tree()

	for side in [-0.62, 0.62]:
		# Headlights live on the rig so they travel with the car.
		var s := SpotLight3D.new()
		s.light_color = Color(1.0, 0.95, 0.8)
		s.light_energy = 7.0
		s.spot_range = 65.0
		s.spot_angle = 30.0
		s.shadow_enabled = true
		s.position = Vector3(side, 0.75, -2.0)
		s.rotation_degrees.x = -4.0
		rig.add_child(s)


## Builds the asphalt strip as straight segments between consecutive route
## points — the same "sample a polyline" technique used for the Babel tower
## ramp — so the road climbs and curves instead of being one flat rectangle.
func _build_road() -> void:
	var mat := ProcMat.asphalt()
	for i in range(ROUTE_POINTS.size() - 1):
		_road_segment(ROUTE_POINTS[i], ROUTE_POINTS[i + 1], mat)
	# One extra segment continuing past the crash point so the road doesn't
	# visibly end mid-air under the wreck.
	var last := ROUTE_POINTS.size() - 1
	var dir := (ROUTE_POINTS[last] - ROUTE_POINTS[last - 1]).normalized()
	_road_segment(ROUTE_POINTS[last], ROUTE_POINTS[last] + dir * 20.0, mat)


func _road_segment(a: Vector3, b: Vector3, mat: Material, width := 7.0) -> void:
	var d := b - a
	var horiz := Vector3(d.x, 0.0, d.z)
	var len_h := horiz.length()
	if len_h < 0.001:
		return
	var yaw := rad_to_deg(atan2(horiz.x, horiz.z))
	var pitch := -rad_to_deg(atan2(d.y, len_h))
	ForestBuilder.solid_box(self, (a + b) * 0.5 + Vector3(0, -0.04, 0), Vector3(width, 0.08, d.length() + 1.2), mat, yaw, pitch)


## Scatters trees perpendicular to the road's own direction at each point
## along it, instead of relative to a fixed world axis — so the tree line
## follows the curves instead of drifting onto (or away from) the road.
func _scatter_trees_along_route() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var corridor := 4.4
	var d := 0.0
	while d < _crash_dist + 120.0:
		var sample := _sample_route(d)
		var dir := Vector3(-sin(sample["yaw"]), 0, -cos(sample["yaw"]))
		var perp := Vector3(dir.z, 0, -dir.x)
		for side in [-1.0, 1.0]:
			if rng.randf() < 0.86:
				var dist := corridor + pow(rng.randf(), 2.4) * 30.0
				var pos: Vector3 = sample["pos"] + perp * (side * dist) + dir * rng.randf_range(-1.1, 1.1)
				pos.y = 0.0
				ForestBuilder.tree(self, pos, rng.randf_range(0.9, 2.0))
			if rng.randf() < 0.5:
				var near: Vector3 = sample["pos"] + perp * (side * (corridor * 0.55 + rng.randf() * corridor))
				near.y = 0.0
				if rng.randf() < 0.3:
					ForestBuilder.rock(self, near, rng.randf_range(0.35, 0.85))
				else:
					ForestBuilder.bush(self, near, rng.randf_range(0.6, 1.3))
		d += 2.3


## A tree squarely in the road's shoulder at the crash point, positioned
## exactly where the swerve carries the car — the crash has something
## visible to actually hit, instead of happening in empty air.
func _build_crash_tree() -> void:
	var sample := _sample_route(_crash_dist + 4.0)
	var pos: Vector3 = sample["pos"] + Vector3(SWERVE_TARGET_2, 0.0, 0.0)
	pos.y = sample["pos"].y
	ForestBuilder.tree(self, pos, 2.6)
	ForestBuilder.rock(self, pos + Vector3(0.6, 0, 0.4), 1.1)


func _build_dashboard() -> void:
	var dash_mat := ProcMat.flat(Color(0.05, 0.048, 0.055), 0.85)
	var dash_mat_2 := ProcMat.flat(Color(0.07, 0.065, 0.07), 0.7)
	var trim_mat := ProcMat.textured("wood", Color(0.18, 0.11, 0.06), 0.55, 0.0, 2.0)

	# Dash pad: a stepped, multi-panel silhouette instead of one flat slab.
	ForestBuilder.box(rig, Vector3(0, 0.86, -0.72), Vector3(1.9, 0.1, 0.4), dash_mat)
	ForestBuilder.box(rig, Vector3(0, 0.92, -0.86), Vector3(1.86, 0.06, 0.14), dash_mat_2)
	ForestBuilder.box(rig, Vector3(0.55, 0.8, -0.45), Vector3(0.68, 0.1, 0.36), dash_mat)
	ForestBuilder.box(rig, Vector3(0.55, 0.86, -0.6), Vector3(0.6, 0.03, 0.1), trim_mat)

	# Air vents: small recessed dark slats, not just a blank panel.
	for vx in [-0.62, -0.2, 0.85]:
		ForestBuilder.box(rig, Vector3(vx, 0.85, -0.86), Vector3(0.14, 0.04, 0.02), ProcMat.flat(Color(0.02, 0.02, 0.025)))

	# Steering wheel: a proper rim + hub + three spokes instead of a bare torus.
	var wheel_center := Vector3(-0.38, 0.92, -0.42)
	var wheel_mat := ProcMat.flat(Color(0.05, 0.045, 0.05), 0.55)
	var wheel := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.14
	torus.outer_radius = 0.185
	wheel.mesh = torus
	wheel.position = wheel_center
	wheel.rotation_degrees.x = -62.0
	wheel.material_override = wheel_mat
	rig.add_child(wheel)
	var hub := MeshInstance3D.new()
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = 0.055
	hub_mesh.bottom_radius = 0.055
	hub_mesh.height = 0.05
	hub.mesh = hub_mesh
	hub.position = wheel_center
	hub.rotation_degrees.x = 28.0
	hub.material_override = ProcMat.flat(Color(0.08, 0.07, 0.075), 0.4, 0.3)
	rig.add_child(hub)
	for spoke_i in 3:
		var ang := spoke_i * TAU / 3.0 + PI * 0.5
		var spoke := ForestBuilder.box(rig, wheel_center + Vector3(cos(ang) * 0.09, sin(ang) * 0.03, sin(ang) * 0.03),
				Vector3(0.16, 0.03, 0.03), wheel_mat)
		spoke.rotation_degrees = Vector3(28.0, 0.0, rad_to_deg(ang))

	# Steering column beneath the wheel.
	ForestBuilder.box(rig, Vector3(-0.38, 0.78, -0.35), Vector3(0.08, 0.32, 0.08), dash_mat)

	# Instrument cluster: two round gauges (speedometer, tachometer) with
	# glowing rims and needles, not a single flat glow strip.
	_build_gauge(wheel_center + Vector3(-0.16, 0.08, -0.26), 0.11, -0.35)
	_build_gauge(wheel_center + Vector3(0.14, 0.08, -0.26), 0.09, 0.15)
	var dash_glow := OmniLight3D.new()
	dash_glow.light_color = Color(0.85, 0.6, 0.25)
	dash_glow.light_energy = 0.4
	dash_glow.omni_range = 1.4
	dash_glow.position = wheel_center + Vector3(0, 0.1, -0.2)
	rig.add_child(dash_glow)

	# Rearview mirror, hanging from the roofline.
	var mirror := ForestBuilder.box(rig, Vector3(0.02, 1.42, -0.68), Vector3(0.26, 0.09, 0.03),
			ProcMat.flat(Color(0.1, 0.11, 0.13), 0.25, 0.55))
	mirror.rotation_degrees.x = 12.0
	ForestBuilder.box(rig, Vector3(0.02, 1.5, -0.62), Vector3(0.03, 0.07, 0.03), dash_mat)

	# Gear shifter with a knob, on the center console.
	ForestBuilder.box(rig, Vector3(0.2, 0.7, -0.3), Vector3(0.055, 0.2, 0.055), dash_mat)
	var knob := MeshInstance3D.new()
	var knob_mesh := SphereMesh.new()
	knob_mesh.radius = 0.045
	knob_mesh.height = 0.09
	knob.mesh = knob_mesh
	knob.position = Vector3(0.2, 0.81, -0.3)
	knob.material_override = trim_mat
	rig.add_child(knob)

	# Sun visor, folded up against the roofline.
	ForestBuilder.box(rig, Vector3(-0.45, 1.58, -0.5), Vector3(0.55, 0.05, 0.22), dash_mat_2)

	# Seatbelt strap crossing into frame from the shoulder — small detail that
	# reads immediately as "inside a real car" rather than a bare cockpit.
	var belt := ForestBuilder.box(rig, Vector3(-0.62, 1.05, 0.05), Vector3(0.09, 0.9, 0.02),
			ProcMat.flat(Color(0.1, 0.09, 0.08), 0.9))
	belt.rotation_degrees.z = 18.0

	# A-pillars and door trim frame the windshield and both sides.
	ForestBuilder.box(rig, Vector3(0, 1.55, -0.55), Vector3(1.9, 0.08, 0.16), dash_mat)
	ForestBuilder.box(rig, Vector3(-0.93, 1.2, -0.55), Vector3(0.08, 0.9, 0.16), dash_mat)
	ForestBuilder.box(rig, Vector3(0.93, 1.2, -0.55), Vector3(0.08, 0.9, 0.16), dash_mat)
	ForestBuilder.box(rig, Vector3(-0.88, 0.75, 0.1), Vector3(0.1, 0.35, 0.7), dash_mat_2)
	ForestBuilder.box(rig, Vector3(-0.88, 0.95, 0.1), Vector3(0.11, 0.06, 0.5), trim_mat)


func _build_gauge(pos: Vector3, radius: float, needle_angle: float) -> void:
	var face := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.015
	face.mesh = disc
	face.position = pos
	face.rotation_degrees.x = 90.0
	face.material_override = ProcMat.flat(Color(0.02, 0.02, 0.025), 0.6)
	rig.add_child(face)
	var rim := MeshInstance3D.new()
	var rim_torus := TorusMesh.new()
	rim_torus.inner_radius = radius * 0.94
	rim_torus.outer_radius = radius
	rim.mesh = rim_torus
	rim.position = pos
	rim.material_override = ProcMat.emissive(Color(0.85, 0.55, 0.15), 1.2)
	rig.add_child(rim)
	var needle := ForestBuilder.box(rig, pos + Vector3(0, 0.005, 0), Vector3(radius * 1.5, 0.01, 0.012),
			ProcMat.emissive(Color(0.9, 0.65, 0.2), 1.4))
	needle.rotation_degrees.y = rad_to_deg(needle_angle)


func _process(delta: float) -> void:
	if _crashing or rig == null:
		return
	_traveled += DRIVE_SPEED * delta
	var sample := _sample_route(_traveled)
	_current_yaw = lerp_angle(_current_yaw, sample["yaw"], minf(6.0 * delta, 1.0))
	_current_pitch = lerpf(_current_pitch, sample["pitch"], minf(4.0 * delta, 1.0))
	rig.position = sample["pos"] + Vector3(_swerve_offset, 0.0, 0.0)
	rig.rotation.y = _current_yaw + _swerve_yaw_kick
	rig.rotation.x = _current_pitch

	# A continuous, gentle suspension bounce — the difference between a flat
	# highway and a rough mountain road under the wheels.
	_bump_time += delta * (2.2 + DRIVE_SPEED * 0.12)
	var bump := sin(_bump_time) * 0.016 + sin(_bump_time * 2.7 + 1.3) * 0.008
	cam.position = BASE_CAM_POS + Vector3(0, bump, 0)
	rig.rotation.z = sin(_bump_time * 1.1) * 0.007

	if not _deer_spawned and _traveled > _crash_dist - 34.0:
		_deer_spawned = true
		_spawn_deer()
	if _deer_spawned and _traveled >= _crash_dist and not _crashing:
		_crashing = true
		_on_crash_point()


func _run() -> void:
	AudioManager.play_music("metal", -7.0)
	await SceneRouter.fade_in_async(1.6)
	Subtitles.show_line("Hold SPACE to fast-forward", 4.0)
	await wait(2.5)
	say("[radio] ...authorities advise avoiding the old forest road tonight.", 4.5)
	await wait(5.0)
	say("Almost there. Camp's just past the ridge.", 4.0)
	await wait(4.5)
	say("[radio static]", 3.0)
	await wait(3.0)


func _spawn_deer() -> void:
	var sample := _sample_route(_crash_dist - 4.0)
	_deer = Node3D.new()
	add_child(_deer)
	_deer.position = sample["pos"] + Vector3(-15.0, 0.0, 0.0)
	var mat := ProcMat.flat(Color(0.05, 0.042, 0.038))
	ForestBuilder.box(_deer, Vector3(0, 1.0, 0), Vector3(1.5, 0.7, 0.55), mat)
	ForestBuilder.box(_deer, Vector3(0.85, 1.5, 0), Vector3(0.35, 0.4, 0.3), mat)
	for leg_x in [-0.5, 0.0, 0.5]:
		ForestBuilder.box(_deer, Vector3(leg_x, 0.35, 0.18), Vector3(0.09, 0.7, 0.09), mat)
		ForestBuilder.box(_deer, Vector3(leg_x, 0.35, -0.18), Vector3(0.09, 0.7, 0.09), mat)
	ForestBuilder.box(_deer, Vector3(1.05, 1.75, 0.1), Vector3(0.05, 0.35, 0.05), mat)
	ForestBuilder.box(_deer, Vector3(1.05, 1.75, -0.1), Vector3(0.05, 0.35, 0.05), mat)

	var tw := create_tween()
	tw.tween_property(_deer, "position:x", _deer.position.x + 30.0, 2.4).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_deer, "position:y", 0.25, 0.3)
	tw.parallel().tween_property(_deer, "position:y", 0.0, 0.3).set_delay(0.3)

	# The driver reacts a beat before impact: a screech, a hard swerve away
	# from the deer, then a losing fight to correct — ending at the tree.
	AudioManager.play_sfx("screech", -4.0, 1.0)
	AudioManager.play_sfx("whip", -8.0, 1.4)
	var swerve := create_tween()
	swerve.tween_method(func(v: float) -> void: _swerve_yaw_kick = v, 0.0, -0.16, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	swerve.parallel().tween_method(func(v: float) -> void: _swerve_offset = v, 0.0, SWERVE_TARGET_1, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	swerve.tween_method(func(v: float) -> void: _swerve_yaw_kick = v, -0.16, 0.1, 0.35)
	swerve.parallel().tween_method(func(v: float) -> void: _swerve_offset = v, SWERVE_TARGET_1, SWERVE_TARGET_2, 0.6).set_trans(Tween.TRANS_SINE)


func _on_crash_point() -> void:
	AudioManager.stop_music(0.08)
	AudioManager.play_sfx("screech", 0.0, 0.85)
	# Layered impact: the crash itself, glass, and a low rumble underneath it.
	AudioManager.play_sfx("crash", 6.0)
	AudioManager.play_sfx("whip", 2.0, 0.7)
	AudioManager.play_sfx("rumble", -2.0, 0.5)
	if _deer != null:
		_deer.queue_free()

	ScreenEffects.flash(Color(1.0, 1.0, 1.0), 0.95, 0.7)
	ScreenEffects.impact_shock(0.09, 0.7)

	# The swerve resolves into the impact — a hard rotational jolt on every axis.
	var tw := create_tween()
	tw.tween_property(rig, "rotation:y", rig.rotation.y + 0.62, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(rig, "rotation:y", rig.rotation.y + 0.62 - 0.9, 0.22)
	tw.tween_property(rig, "rotation:y", rig.rotation.y + 0.62 - 0.55, 0.2)
	tw.parallel().tween_property(rig, "rotation:x", rig.rotation.x + 0.14, 0.12)
	tw.chain().tween_property(rig, "rotation:x", _current_pitch, 0.5)
	tw.parallel().tween_property(rig, "rotation:z", -0.18, 0.15)
	tw.chain().tween_property(rig, "rotation:z", 0.0, 0.5)

	for i in 22:
		var amp := 0.34 * (1.0 - float(i) / 22.0)
		cam.position = BASE_CAM_POS + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-0.3, 0.3)) * amp
		cam.rotation.z = randf_range(-1, 1) * amp * 0.25
		await wait(0.045)
	cam.position = BASE_CAM_POS
	cam.rotation.z = 0.0

	await SceneRouter.fade_out_async(0.5)
	SceneRouter.cutscene_mode = false
	get_tree().change_scene_to_file(GameState.CHAPTERS["aftermath"])
