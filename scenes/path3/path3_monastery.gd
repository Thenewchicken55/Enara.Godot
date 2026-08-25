extends ChapterBase
## Path 3: The Monastery. Angelic chanting draws you through the cold to an
## empty church — every candle lit, every pew bare — and an Icon that answers
## with Psalm 50. Even here, the storm finds the faithful.

const ICON_POS := Vector3(0, 1.9, -196)

var env: WorldEnvironment
var icon_light: OmniLight3D
var _candle_lights: Array[FlickerLight] = []
var _candle_meshes: Array[MeshInstance3D] = []
var _church_root: Node3D
var _tribulation_done := false


func _ready() -> void:
	AudioManager.play_music("chant", -26.0)
	_build_world()
	_run()


func _build_world() -> void:
	env = ForestBuilder.night_environment(self, 0.045, 0.15)
	ForestBuilder.moonlight(self, 0.2)
	ForestBuilder.ground(self)
	ForestBuilder.trail(self, 200.0)
	ForestBuilder.scatter_trees(self, 220.0, 5.5, 2.2, 31)

	_church_root = Node3D.new()
	add_child(_church_root)
	_build_monastery()

	player = spawn_player(Vector3(0, 0.15, 4), 0.0, 0.0)


func _build_monastery() -> void:
	var stone := ProcMat.stone()
	var dark := ProcMat.dark_stone()
	var base_z := -170.0

	# Enclosure walls with a gate gap facing the trail.
	for seg in [
		{"pos": Vector3(-11, 1.6, base_z - 10), "size": Vector3(0.8, 3.2, 24)},
		{"pos": Vector3(11, 1.6, base_z - 10), "size": Vector3(0.8, 3.2, 24)},
	]:
		ForestBuilder.solid_box(self, seg["pos"], seg["size"], stone)
	ForestBuilder.solid_box(self, Vector3(-4.5, 1.6, base_z + 2), Vector3(13, 3.2, 0.8), stone)
	ForestBuilder.solid_box(self, Vector3(4.5, 1.6, base_z + 2), Vector3(13, 3.2, 0.8), stone)
	# Gate pillars + lintel.
	ForestBuilder.solid_box(self, Vector3(-2.2, 1.9, base_z + 2), Vector3(0.7, 3.8, 0.9), dark)
	ForestBuilder.solid_box(self, Vector3(2.2, 1.9, base_z + 2), Vector3(0.7, 3.8, 0.9), dark)
	ForestBuilder.box(self, Vector3(0, 4.1, base_z + 2), Vector3(5.4, 0.5, 1.0), dark)

	# The church: nave walls with a door gap on +Z face.
	var nave_cz := base_z - 22.0
	var wall_mat := ProcMat.flat(Color(0.32, 0.30, 0.27))
	_church_root.position = Vector3.ZERO
	ForestBuilder.solid_box(self, Vector3(0, 0.1, nave_cz), Vector3(12, 0.2, 20), ProcMat.dirt_trail())
	ForestBuilder.solid_box(self, Vector3(0, 3.0, nave_cz - 10), Vector3(12, 6.0, 0.5), wall_mat)   # back
	ForestBuilder.solid_box(self, Vector3(-6, 3.0, nave_cz), Vector3(0.5, 6.0, 20), wall_mat)       # left
	ForestBuilder.solid_box(self, Vector3(6, 3.0, nave_cz), Vector3(0.5, 6.0, 20), wall_mat)        # right
	ForestBuilder.solid_box(self, Vector3(-3.75, 3.0, nave_cz + 10), Vector3(4.5, 6.0, 0.5), wall_mat)
	ForestBuilder.solid_box(self, Vector3(3.75, 3.0, nave_cz + 10), Vector3(4.5, 6.0, 0.5), wall_mat)
	# Pitched roof (two slabs).
	ForestBuilder.solid_box(self, Vector3(-3.1, 6.9, nave_cz), Vector3(6.6, 0.3, 21), dark, 0.0, 33.0)
	ForestBuilder.solid_box(self, Vector3(3.1, 6.9, nave_cz), Vector3(6.6, 0.3, 21), dark, 0.0, -33.0)

	# Warm windows.
	for wz in [-6.0, -14.0]:
		for wx in [-6.05, 6.05]:
			ForestBuilder.box(self, Vector3(wx, 3.4, nave_cz + wz),
					Vector3(0.08, 1.4, 1.1), ProcMat.emissive(Color(1.0, 0.72, 0.35), 2.2))

	# Pews along a central aisle.
	for row in 5:
		for side in [-1.0, 1.0]:
			ForestBuilder.solid_box(self,
					Vector3(side * 2.6, 0.55, nave_cz - 2.0 - float(row) * 2.4),
					Vector3(3.2, 1.0, 0.9), ProcMat.wood())

	# Candles near the altar.
	for c in [-1.4, -0.7, 0.7, 1.4]:
		var flame_pos := Vector3(c * 0.5 + (0 if absf(c) > 1 else 0), 1.25, nave_cz - 8.6 + absf(c) * 0.3)
		var stick := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.05
		cyl.bottom_radius = 0.06
		cyl.height = 0.5
		stick.mesh = cyl
		stick.position = flame_pos
		stick.material_override = ProcMat.emissive(Color(1.0, 0.85, 0.5), 1.8)
		_church_root.add_child(stick)
		_candle_meshes.append(stick)
		var fl := FlickerLight.new()
		fl.light_color = Color(1.0, 0.75, 0.42)
		fl.light_energy = 1.4
		fl.omni_range = 5.0
		fl.position = flame_pos + Vector3(0, 0.35, 0)
		_church_root.add_child(fl)
		_candle_lights.append(fl)

	# Altar.
	ForestBuilder.solid_box(self, Vector3(0, 0.55, nave_cz - 9.4), Vector3(3.2, 1.1, 1.1), stone)

	# The Icon of Christ: gold frame + glowing mosaic plane.
	var frame := ForestBuilder.box(_church_root,
			Vector3(ICON_POS.x, ICON_POS.y, ICON_POS.z - 0.35),
			Vector3(1.7, 2.2, 0.12), ProcMat.gold())
	frame.visibility_range_end = 80.0
	var icon := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.45, 1.95)
	icon.mesh = quad
	icon.position = Vector3(ICON_POS.x, ICON_POS.y, ICON_POS.z - 0.28)
	icon.material_override = _icon_material()
	_church_root.add_child(icon)
	icon_light = OmniLight3D.new()
	icon_light.light_color = Color(1.0, 0.93, 0.72)
	icon_light.light_energy = 2.0
	icon_light.omni_range = 9.0
	icon_light.position = ICON_POS + Vector3(0, 0, -0.9)
	_church_root.add_child(icon_light)


## A stylized mosaic: shimmering gold field, radiant halo, and a cross.
func _icon_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded;

void fragment() {
	vec2 uv = UV;
	vec2 c = uv - vec2(0.5);
	float r = length(c);
	vec3 gold = vec3(0.83, 0.62, 0.18);
	float tile = sin(uv.x * 46.0) * sin(uv.y * 46.0);
	vec3 col = gold * (0.72 + 0.28 * tile);
	float halo = smoothstep(0.36, 0.30, r);
	col = mix(col, vec3(1.0, 0.96, 0.82), halo * 0.92);
	bool cross_v = abs(c.x) < 0.018 && abs(c.y) < 0.24;
	bool cross_h = abs(c.y) < 0.018 && abs(c.x) < 0.15;
	if (cross_v || cross_h) {
		col = vec3(1.0, 0.98, 0.92);
	}
	if (uv.x < 0.04 || uv.x > 0.96 || uv.y < 0.04 || uv.y > 0.96) {
		col = gold * 1.25;
	}
	ALBEDO = col;
	EMISSION = col * (0.55 + 0.18 * sin(TIME * 1.7));
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat


func _process(_delta: float) -> void:
	# Chant grows as you approach the gate.
	if player != null:
		var dist: float = clampf(absf(player.global_position.z - (-172.0)) / 180.0, 0.0, 1.0)
		var db: float = lerpf(-4.0, -26.0, dist)
		if _tribulation_done or not _tribulation_active():
			AudioManager.set_music_volume(db)


func _tribulation_active() -> bool:
	return _tribulation_started and not _tribulation_done


var _tribulation_started := false


func _run() -> void:
	await SceneRouter.fade_in_async(2.2)
	await say_wait("Singing. Far away. Voices braided into one rope of sound.", 4.2)

	var forest_zone := make_trigger(Vector3(10, 4, 4), Vector3(0, 1, -90))
	await forest_zone.triggered
	say("The chant pulls you forward like a hand on your collar.", 4.0)

	var gate_zone := make_trigger(Vector3(8, 5, 4), Vector3(0, 1, -168))
	await gate_zone.triggered
	AudioManager.play_sfx("bell", -10.0)
	await say_wait("The gate stands open. The courtyard is empty.", 3.6)

	make_interactable("Enter the church", Vector3(0, 1.4, -180.8), Vector3(3, 3, 1.6),
			func(_p: Node) -> void: _enter_church())


func _enter_church() -> void:
	checkpoint("ending")
	player.frozen = true
	await wait(0.6)
	await DialogueSystem.start([
		{"speaker": "", "text": "Every candle lit. Every pew bare. The liturgy pours through the walls — from nowhere."},
		{"speaker": "", "text": "At the altar: one Icon. Gold, and light, and a face that has been expecting you."},
	])
	player.frozen = false

	make_interactable("Behold the Icon", Vector3(ICON_POS.x, 1.6, ICON_POS.z + 1.2), Vector3(2.2, 2.6, 1.4),
			func(_p: Node) -> void: _pray_psalm())


## Psalm 50 (KJV). Each verse raises the light; tribulation strikes mid-psalm.
func _pray_psalm() -> void:
	player.frozen = true
	_tribulation_started = true

	var verses := [
		"Have mercy upon me, O God, according to thy lovingkindness: blot out my transgressions.",
		"Wash me thoroughly from mine iniquity, and cleanse me from my sin.",
		"Create in me a clean heart, O God; and renew a right spirit within me.",
		"Cast me not away from thy presence; and take not thy holy spirit from me.",
		"Restore unto me the joy of thy salvation; and uphold me with thy free spirit.",
	]

	var energies := [2.6, 3.2, 3.8]
	for i in 3:
		AudioManager.set_music_volume(-2.0)
		icon_light.light_energy = energies[i]
		await DialogueSystem.start([{"speaker": "Psalm 50", "text": verses[i]}])

	# Tribulation even here.
	_tribulation_done = true
	AudioManager.play_sfx("rumble", -4.0)
	player.shake(1.8)
	icon_light.light_energy = 0.4
	for fl in _candle_lights:
		fl.visible = false
	for cm in _candle_meshes:
		cm.visible = false
	env.environment.fog_density = 0.07
	AudioManager.play_music("wind", -8.0)
	await say_wait("The candles die at once. The chant stops mid-word.", 3.8)
	await say_wait("Even here, the storm comes. Even the kneeling are shaken.", 4.2)

	AudioManager.play_sfx("heartbeat", -12.0)
	for i in [3, 4]:
		await DialogueSystem.start([{"speaker": "Psalm 50", "text": verses[i]}])

	# Dawn returns warmer than before.
	AudioManager.stop_music(0.4)
	AudioManager.play_music("chant", -6.0)
	icon_light.light_energy = 5.0
	icon_light.light_color = Color(1.0, 0.97, 0.85)
	AudioManager.play_sfx("bell", -6.0)
	env.environment.fog_density = 0.03
	await DialogueSystem.start([
		{"speaker": "", "text": "The candles relight themselves. Of course they do."},
		{"speaker": "", "text": "You were never promised the storm would pass you by. Only that you would not face it unaccompanied."},
	])
	GameState.set_flag("psalm_sung")
	checkpoint("ending")
	player.frozen = false
	say("(Walk back out when you are ready.)", 4.0)

	make_interactable("Leave the church", Vector3(0, 1.4, -180.8), Vector3(3, 3, 1.6),
			func(_p: Node) -> void:
				Subtitles.hide_line()
				GameState.go_to_chapter("ending"))
