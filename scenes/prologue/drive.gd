extends ChapterBase
## Prologue, part 1: the night drive. On-rails first-person cutscene —
## dashboard, headlights, metal music, a sign for the camp... and a deer.

const DRIVE_SPEED := 19.0
const CRASH_Z := -235.0

var rig: Node3D
var cam: Camera3D
var _deer_spawned := false
var _crashing := false
var _deer: Node3D


func _ready() -> void:
	SceneRouter.cutscene_mode = true
	SceneRouter.force_black()
	_build_world()

	rig = Node3D.new()
	add_child(rig)
	rig.position = Vector3(0, 0, 20)

	cam = Camera3D.new()
	cam.position = Vector3(-0.38, 1.15, 0.25)
	cam.fov = 72.0
	cam.current = true
	rig.add_child(cam)

	_build_dashboard()
	_run()


func _build_world() -> void:
	ForestBuilder.night_environment(self, 0.028, 0.2)
	ForestBuilder.moonlight(self, 0.3)
	ForestBuilder.ground(self)
	ForestBuilder.road(self, 420.0, 7.0)
	ForestBuilder.scatter_trees(self, 440.0, 6.5, 2.2, 777)
	ForestBuilder.sign_post(self, Vector3(4.4, 0, -60), -12.0, "CAMP   2 MI")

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


func _build_dashboard() -> void:
	var dash_mat := ProcMat.flat(Color(0.055, 0.05, 0.06), 0.85)
	ForestBuilder.box(rig, Vector3(0, 0.88, -0.72), Vector3(1.9, 0.14, 0.42), dash_mat)
	ForestBuilder.box(rig, Vector3(0.55, 0.82, -0.45), Vector3(0.7, 0.1, 0.35), dash_mat)
	var wheel := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.13
	torus.outer_radius = 0.19
	wheel.mesh = torus
	wheel.position = Vector3(-0.38, 0.92, -0.42)
	wheel.rotation_degrees.x = -62.0
	wheel.material_override = ProcMat.flat(Color(0.07, 0.065, 0.07))
	rig.add_child(wheel)
	# A-pillar and roof edge frame the view.
	ForestBuilder.box(rig, Vector3(0, 1.55, -0.55), Vector3(1.9, 0.08, 0.16), dash_mat)
	ForestBuilder.box(rig, Vector3(-0.93, 1.2, -0.55), Vector3(0.08, 0.9, 0.16), dash_mat)


func _process(delta: float) -> void:
	if _crashing or rig == null:
		return
	rig.position.z -= DRIVE_SPEED * delta
	if not _deer_spawned and rig.position.z < CRASH_Z + 34.0:
		_deer_spawned = true
		_spawn_deer()
	if _deer_spawned and rig.position.z <= CRASH_Z and not _crashing:
		_crashing = true
		_on_crash_point()


func _run() -> void:
	await wait(0.5)
	Subtitles.show_line("Hold SPACE to fast-forward", 4.0)
	AudioManager.play_music("metal", -7.0)
	await SceneRouter.fade_in_async(1.6)
	await wait(2.5)
	say("[radio] ...authorities advise avoiding the old forest road tonight.", 4.5)
	await wait(5.0)
	say("Almost there. Camp's just past the ridge.", 4.0)
	await wait(4.5)
	say("[radio static]", 3.0)
	await wait(3.0)


func _spawn_deer() -> void:
	_deer = Node3D.new()
	add_child(_deer)
	_deer.position = Vector3(-15.0, 0.0, CRASH_Z - 4.0)
	var mat := ProcMat.flat(Color(0.05, 0.042, 0.038))
	ForestBuilder.box(_deer, Vector3(0, 1.0, 0), Vector3(1.5, 0.7, 0.55), mat)
	ForestBuilder.box(_deer, Vector3(0.85, 1.5, 0), Vector3(0.35, 0.4, 0.3), mat)
	for leg_x in [-0.5, 0.0, 0.5]:
		ForestBuilder.box(_deer, Vector3(leg_x, 0.35, 0.18), Vector3(0.09, 0.7, 0.09), mat)
		ForestBuilder.box(_deer, Vector3(leg_x, 0.35, -0.18), Vector3(0.09, 0.7, 0.09), mat)
	ForestBuilder.box(_deer, Vector3(1.05, 1.75, 0.1), Vector3(0.05, 0.35, 0.05), mat)
	ForestBuilder.box(_deer, Vector3(1.05, 1.75, -0.1), Vector3(0.05, 0.35, 0.05), mat)

	var tw := create_tween()
	tw.tween_property(_deer, "position:x", 15.0, 2.4).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_deer, "position:y", 0.25, 0.3)
	tw.parallel().tween_property(_deer, "position:y", 0.0, 0.3).set_delay(0.3)


func _on_crash_point() -> void:
	AudioManager.stop_music(0.08)
	AudioManager.play_sfx("crash", 6.0)
	if _deer != null:
		_deer.queue_free()
	# The swerve, the impact, the dark.
	var tw := create_tween()
	tw.tween_property(rig, "rotation:y", 0.5, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(rig, "rotation:y", -0.22, 0.22)
	tw.tween_property(rig, "rotation:y", 0.05, 0.18)
	for i in 10:
		cam.position = Vector3(-0.38, 1.15, 0.25) + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.24
		await wait(0.05)
	await SceneRouter.fade_out_async(0.3)
	SceneRouter.cutscene_mode = false
	get_tree().change_scene_to_file(GameState.CHAPTERS["aftermath"])
