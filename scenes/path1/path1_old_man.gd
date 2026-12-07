extends ChapterBase
## Path 1: The Old Man. An angel's warning, a golden idol with a bargain,
## a shivering companion as the world darkens — and the truth at the end
## of the rope.

var env: WorldEnvironment
var moon: DirectionalLight3D
var idol_head: Node3D
var idol: Node3D
var church: Node3D
var church_light: OmniLight3D
var idol_zone: TriggerZone
var old_man: NPC
var devil: Node3D
var devil_vessels: Array[Node3D] = []
var _devil_active := false
var _idol_conversation_active := false
var _bell_elapsed := 0.0
var _church_hymn_started := false
var _church_hymn_stopped := false
var _church_door: Interactable
var _icon_interactable: Interactable
var _abbot: NPC
var _church_interior: Node3D
var woman: NPC
var _world_root: Node3D


func _ready() -> void:
	AudioManager.play_music("wind", -10.0)
	_build_world()
	_run()


func _build_world() -> void:
	_world_root = Node3D.new()
	add_child(_world_root)

	env = ForestBuilder.night_environment(_world_root, 0.05, 0.14, "path1")
	moon = ForestBuilder.moonlight(_world_root, 0.16)
	ForestBuilder.ground(_world_root)
	ForestBuilder.trail(_world_root, 380.0)
	ForestBuilder.trail_curbs(_world_root, 380.0)
	ForestBuilder.trail_markers(_world_root, 380.0, 2.6, 20.0, 505)
	ForestBuilder.scatter_trees(_world_root, 400.0, 3.4, 2.2, 133)
	# Fireflies drifting through the woodland corridor — a small, motivated
	# touch of ambient life against the near-black tree line.
	ForestBuilder.particles(_world_root, Vector3(0, 1.3, -180), Vector3(26, 3, 320), Color(0.75, 0.95, 0.4, 0.55), 55, 0.04, 0.12)
	# The church is the visible destination: bells guide the player through fog.
	church = Node3D.new()
	_world_root.add_child(church)
	church.position = Vector3(0, 0, -315)
	# Leave the front face open so the door interaction can be reached.
	ForestBuilder.solid_box(church, Vector3(-5.0, 4.0, 0), Vector3(4.0, 8, 22), ProcMat.stone())
	ForestBuilder.solid_box(church, Vector3(5.0, 4.0, 0), Vector3(4.0, 8, 22), ProcMat.stone())
	ForestBuilder.solid_box(church, Vector3(0, 7.0, 0), Vector3(6.0, 2.0, 22), ProcMat.stone())
	ForestBuilder.solid_box(church, Vector3(0, 8.0, 0), Vector3(3.0, 3.0, 3.0), ProcMat.dark_stone())
	ForestBuilder.box(church, Vector3(0, 11.0, 0), Vector3(0.7, 5.0, 0.7), ProcMat.dark_stone())
	ForestBuilder.box(church, Vector3(0, 12.5, 0), Vector3(3.0, 0.7, 0.7), ProcMat.dark_stone())
	church_light = OmniLight3D.new()
	church_light.light_color = Color(1.0, 0.78, 0.38)
	church_light.light_energy = 2.2
	church_light.omni_range = 22.0
	church_light.position = Vector3(0, 5.0, -313)
	_world_root.add_child(church_light)
	ForestBuilder.particles(_world_root, Vector3(0, 2.0, -150), Vector3(22, 2, 100), Color(0.95, 0.78, 0.42, 0.07), 35, 0.04, 0.08)

	player = spawn_player(Vector3(0, 0.15, 4), 0.0, 0.0)


func _process(delta: float) -> void:
	_bell_elapsed += delta
	if _bell_elapsed > 18.0 and is_instance_valid(player) and player.global_position.z > -292.0:
		_bell_elapsed = 0.0
		AudioManager.play_sfx("bell", -16.0, randf_range(0.52, 0.68))
	if is_instance_valid(church) and is_instance_valid(player):
		var church_distance := maxf(0.0, player.global_position.distance_to(church.global_position) - 8.0)
		if church_distance < 100.0 and not _church_hymn_started:
			_church_hymn_started = true
			AudioManager.play_church_hymn(-30.0, 3.0)
		if _church_hymn_started and not _church_hymn_stopped:
			var hymn_volume := lerpf(-4.0, -30.0, clampf(church_distance / 100.0, 0.0, 1.0))
			AudioManager.set_music_volume(hymn_volume)
	if idol_head != null and _idol_conversation_active and is_instance_valid(player):
		var direction := (player.global_position + Vector3(0, 1.7, 0)) - idol_head.global_position
		if direction.length() > 0.1:
			var desired := atan2(direction.x, direction.z)
			idol_head.global_rotation.y = lerp_angle(idol_head.global_rotation.y, desired, 0.12)


func _run() -> void:
	await SceneRouter.fade_in_async(2.0)
	await _angel_encounter()
	await _devil_encounter()
	await _idol_encounter()
	# The Baal-covenant route already redirects to its own scene above; only
	# the surviving route meets the old man's temptation and noose vision.
	if not GameState.get_flag("baal_covenant"):
		await _old_man_temptation()
	await _church_arrival()


# -------------------------------------------------------------- stage one ---

func _angel_encounter() -> void:
	var angel := NPC.new(1.95, Color(1, 1, 1), true)
	add_child(angel)
	angel.position = Vector3(0, 0.1, -30)
	var zone := make_trigger(Vector3(10, 4, 4), Vector3(0, 1, -24))
	await zone.triggered

	player.frozen = true
	AudioManager.play_sfx("bell", -8.0)
	ScreenEffects.divine_flash(0.9, 2.2)
	await wait(0.8)
	await DialogueSystem.start([
		{"speaker": "The Light", "text": "Keep walking, traveler. The way is longer than the dark."},
		{"speaker": "The Light", "text": "Whatever you meet on this road — speak with no one. Touch nothing. Not everything here wants you home."},
		{"speaker": "", "text": "The light folds into the mist and is gone."},
	])
	AudioManager.play_sfx("bell", -12.0, 1.3)
	angel.visible = false
	player.frozen = false


# ---------------------------------------------------------- devil encounter --

func _build_devil(pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "DevilInSnares"
	add_child(root)
	root.position = pos
	root.rotation.y = PI

	# A gaunt body with no ordinary clothing: only dark vessels, feathers,
	# hanging cords, and visible snares cover him.
	var body := MeshInstance3D.new()
	var torso := CapsuleMesh.new()
	torso.radius = 0.34
	torso.height = 1.8
	body.mesh = torso
	body.position.y = 1.15
	body.material_override = ProcMat.flat(Color(0.11, 0.075, 0.065), 1.0)
	root.add_child(body)
	var head := MeshInstance3D.new()
	var skull := SphereMesh.new()
	skull.radius = 0.27
	skull.height = 0.54
	head.mesh = skull
	head.position.y = 2.35
	head.material_override = ProcMat.flat(Color(0.14, 0.08, 0.07), 1.0)
	root.add_child(head)

	# Vessels distributed around head, ears, mouth, chest, belly, hands,
	# shoulders, thighs, and feet. Each is deliberately readable in silhouette.
	var vessel_positions := [
		Vector3(0, 2.75, 0), Vector3(-0.38, 2.4, 0), Vector3(0.38, 2.4, 0),
		Vector3(0, 2.05, 0.2), Vector3(0, 1.7, 0.22), Vector3(0, 1.15, 0.22),
		Vector3(-0.55, 1.65, 0), Vector3(0.55, 1.65, 0),
		Vector3(-0.45, 0.75, 0), Vector3(0.45, 0.75, 0),
		Vector3(-0.25, 0.15, 0.08), Vector3(0.25, 0.15, 0.08),
	]
	for vessel_pos in vessel_positions:
		var vessel := MeshInstance3D.new()
		var jar := SphereMesh.new()
		jar.radius = 0.16
		jar.height = 0.32
		vessel.mesh = jar
		vessel.position = vessel_pos
		vessel.scale = Vector3(0.9, 1.3, 0.9)
		vessel.material_override = ProcMat.flat(Color(0.025, 0.018, 0.018), 0.65, 0.45)
		root.add_child(vessel)
		devil_vessels.append(vessel)
		var feather := MeshInstance3D.new()
		var feather_mesh := QuadMesh.new()
		feather_mesh.size = Vector2(0.22, 0.5)
		feather.mesh = feather_mesh
		feather.position = vessel_pos + Vector3(0, 0.28, 0.1)
		feather.rotation_degrees.z = randf_range(-28.0, 28.0)
		feather.material_override = ProcMat.flat(Color(0.16, 0.12, 0.11), 1.0)
		root.add_child(feather)
		# Thin cord from vessel to body.
		ForestBuilder.box(root, vessel_pos + Vector3(0, 0.08, -0.06), Vector3(0.035, 0.4, 0.035), ProcMat.flat(Color(0.18, 0.12, 0.1)))

	# Several unmistakable snares/traps around limbs and behind shoulders.
	for trap_pos in [Vector3(-0.7, 1.1, 0.18), Vector3(0.7, 1.1, 0.18), Vector3(-0.62, 0.35, 0.2), Vector3(0.62, 0.35, 0.2), Vector3(0, 1.0, -0.38)]:
		var snare := MeshInstance3D.new()
		var loop := TorusMesh.new()
		loop.inner_radius = 0.18
		loop.outer_radius = 0.035
		snare.mesh = loop
		snare.position = trap_pos
		snare.rotation_degrees = Vector3(90, randf_range(0, 360), 0)
		snare.material_override = ProcMat.flat(Color(0.22, 0.12, 0.08), 0.8, 0.25)
		root.add_child(snare)
		devil_vessels.append(snare)

	var eye_light := OmniLight3D.new()
	eye_light.light_color = Color(0.8, 0.08, 0.03)
	eye_light.light_energy = 1.2
	eye_light.omni_range = 4.0
	eye_light.position = Vector3(0, 2.35, 0.35)
	root.add_child(eye_light)
	return root


func _devil_encounter() -> void:
	devil = _build_devil(Vector3(0, 0.1, -78))
	var zone := make_trigger(Vector3(10, 4, 5), Vector3(0, 1, -70))
	await zone.triggered
	_devil_active = true
	player.frozen = true
	AudioManager.play_sfx("creak", -10.0, 0.65)
	await DialogueSystem.start([
		{"speaker": "", "text": "An old man stands in the road, burdened with vessels. Feathers tremble from every one. He wears them instead of clothing."},
		{"speaker": "Old Man", "text": "What are you doing, wandering in this desert?"},
		{"speaker": "You", "text": "I desire to find God and am fleeing from error. But who are you? What are these things?"},
		{"speaker": "Old Man", "text": "I am the one you call Satan and the Devil. These are the means by which I lead people astray — a bait for every part of the body."},
		{"speaker": "Old Man", "text": "I speak because the One who permits you to see me constrains me to answer. Learn the craft, then: desire, drowsiness, disobedience, pride, gluttony, envy, violence, and the traps laid behind your own confidence."},
	])
	var choice := await DialogueSystem.ask("The vessels clatter. Which temptation do you ask him to explain?", [
		"The vessel around your head.",
		"The vessels around your mouth and chest.",
		"The snares around your hands and feet.",
		"Why tell me any of this?",
		"Cross yourself and say nothing.",
		"Ask why he is covered in traps.",
	])
	match choice:
		0:
			await DialogueSystem.start([
				{"speaker": "Old Man", "text": "For the student of Scripture: a headache. For the one who would keep vigil in hymns and prayers: drowsiness. I make the good work feel impossible before it begins."},
			])
		1:
			await DialogueSystem.start([
				{"speaker": "Old Man", "text": "At the mouth I hang pleasant food, slander, and foul speech. At the chest I pour in impious thoughts, then erase the memory of the life to come through forgetfulness."},
			])
		2:
			await DialogueSystem.start([
				{"speaker": "Old Man", "text": "In my hands: envy and murder. On my back: traps for those confident in their own strength. Around my feet: snares sprinkled across the road of piety."},
			])
		3:
			await DialogueSystem.start([
				{"speaker": "Old Man", "text": "Because I have been defeated by those who hope in God. You burn me whenever you remember that you are not your own weapon."},
			])
		4:
			await DialogueSystem.start([
				{"speaker": "", "text": "You cross yourself. The feathers flare as though a wind has passed through them."},
			])
		5:
			await DialogueSystem.start([
				{"speaker": "You", "text": "Why are you covered in traps?"},
				{"speaker": "Old Man", "text": "Because a trap is easier to step into when it looks like part of the road. Pride makes the snare invisible."},
			])
	# Every branch ends in the same spiritual response; the Devil cannot choose
	# whether to vanish once Divine power has exposed him.
	await DialogueSystem.start([
		{"speaker": "You", "text": "Blessed is God, who has handed you over to those who hope in Him, to your shame."},
		{"speaker": "Old Man", "text": "No. Do not—"},
	])
	await _devil_vanish()
	_devil_active = false
	player.frozen = false


func _devil_vanish() -> void:
	AudioManager.play_sfx("crash", -14.0, 0.55)
	var puff := ForestBuilder.particles(self, devil.global_position + Vector3(0, 1.2, 0), Vector3(0.8, 1.4, 0.8), Color(0.12, 0.1, 0.1, 0.5), 90, 0.08, 0.7)
	devil.visible = false
	await wait(1.0)
	if is_instance_valid(devil):
		devil.queue_free()


# -------------------------------------------------------------- stage two ---

func _build_idol(pos: Vector3) -> Node3D:
	var idol_node := Node3D.new()
	add_child(idol_node)
	idol_node.position = pos
	idol_node.rotation_degrees.y = 35.0

	ForestBuilder.solid_box(idol_node, Vector3(0, 0.35, 0), Vector3(1.6, 0.7, 1.6), ProcMat.dark_stone())
	ForestBuilder.box(idol_node, Vector3(0, 1.15, 0), Vector3(1.0, 0.9, 0.8), ProcMat.gold())
	var torso := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.42
	cyl.bottom_radius = 0.55
	cyl.height = 1.15
	torso.mesh = cyl
	torso.position.y = 2.1
	torso.material_override = ProcMat.gold()
	idol_node.add_child(torso)
	# Folded arms.
	ForestBuilder.box(idol_node, Vector3(-0.45, 2.25, 0.32), Vector3(0.28, 0.22, 0.62), ProcMat.gold(), 20.0)
	ForestBuilder.box(idol_node, Vector3(0.45, 2.25, 0.32), Vector3(0.28, 0.22, 0.62), ProcMat.gold(), -20.0)

	idol_head = Node3D.new()
	idol_head.position.y = 2.95
	idol_node.add_child(idol_head)
	var skull := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.3
	sph.height = 0.6
	skull.mesh = sph
	idol_head.add_child(skull)
	for eye_x in [-0.11, 0.11]:
		var gem := MeshInstance3D.new()
		var g := SphereMesh.new()
		g.radius = 0.05
		g.height = 0.1
		gem.mesh = g
		gem.position = Vector3(eye_x, 0.04, 0.26)
		gem.material_override = ProcMat.emissive(Color(0.8, 0.1, 0.08), 3.0)
		idol_head.add_child(gem)
	ForestBuilder.box(idol_head, Vector3(0, 0.34, 0), Vector3(0.06, 0.18, 0.06), ProcMat.gold())
	return idol_node


func _idol_encounter() -> void:
	idol = _build_idol(Vector3(-2.2, 0, -122))
	idol_zone = make_trigger(Vector3(10, 4, 4), Vector3(0, 1, -116))
	await idol_zone.triggered

	_idol_conversation_active = true
	player.frozen = true
	AudioManager.play_sfx("creak", -8.0)
	await DialogueSystem.start([
		{"speaker": "", "text": "Gold, in the middle of nowhere. Its eyes find you before your feet stop."},
		{"speaker": "Baal", "text": "Well, well. A pilgrim, all bones and mud. Come closer, little one. Gold does not bite."},
		{"speaker": "Baal", "text": "You seek a way through this forest. I know a shortcut. I ask such a little thing in return."},
	])

	var choice: int = await DialogueSystem.ask("The golden face waits. What do you do?", [
		"Ask: What are you?",
		"Ask: What do you want from me?",
		"Shake your head and refuse.",
		"Say the quick prayer.",
		"Leave.",
		"Worship Baal. Bow down and accept the covenant.",
	])

	match choice:
		0:
			await DialogueSystem.start([
				{"speaker": "You", "text": "What are you?"},
				{"speaker": "Baal", "text": "A name older than your prayers. A mouth for every hunger you have dressed up as a need."},
			])
			await _idol_followup()
		1:
			await DialogueSystem.start([
				{"speaker": "You", "text": "What do you want from me?"},
				{"speaker": "Baal", "text": "Nothing grand. A bow. A mark. Your agreement that I can give you what Heaven withholds."},
			])
			await _idol_followup()
		2:
			GameState.set_flag("shook_head_at_baal")
			await DialogueSystem.start([
				{"speaker": "", "text": "You shake your head. The gold face follows the movement."},
				{"speaker": "Baal", "text": "You will nod eventually. Everyone nods when the night gets long enough."},
			])
			_dim_idol(idol)
		3:
			GameState.set_flag("prayed_before_idol")
			await DialogueSystem.start([
				{"speaker": "You", "text": "Lord Jesus Christ, Son of God, have mercy on me, a sinner."},
				{"speaker": "Baal", "text": "Do not bring that name into my forest."},
				{"speaker": "", "text": "You keep walking. The bells ahead answer faintly."},
			])
			_dim_idol(idol)
		4:
			await DialogueSystem.start([{"speaker": "", "text": "You turn your back and walk toward the bells."}])
			_dim_idol(idol)
		5:
			await _worship_baal(idol)
			return

	_idol_conversation_active = false
	player.frozen = false


func _idol_followup() -> void:
	var follow: int = await DialogueSystem.ask("Baal tilts his head. The gold catches the moon.", [
		"Shake your head.",
		"Say the quick prayer.",
		"Leave.",
		"Worship Baal and accept the covenant.",
	])
	match follow:
		0:
			GameState.set_flag("shook_head_at_baal")
			await DialogueSystem.start([{"speaker": "Baal", "text": "That little gesture will not save you."}])
			_dim_idol(idol)
		1:
			GameState.set_flag("prayed_before_idol")
			await DialogueSystem.start([{"speaker": "", "text": "You whisper the prayer. The bells grow clearer."}])
			_dim_idol(idol)
		2:
			await DialogueSystem.start([{"speaker": "", "text": "You leave the statue staring after you, its neck turned too far."}])
			_dim_idol(idol)
		3:
			await _worship_baal(idol)


func _worship_baal(idol_node: Node3D) -> void:
	GameState.set_flag("bowed_to_idol")
	GameState.set_flag("baal_covenant")
	_idol_conversation_active = false
	player.frozen = true
	await DialogueSystem.start([
		{"speaker": "Baal", "text": "Yes. That is all. Kneel, and I will make the world open its doors."},
		{"speaker": "", "text": "Your knees touch the earth. The statue leans close enough to breathe gold into your ear."},
		{"speaker": "Baal", "text": "I give you rescue. You give me agreement. Wear my covenant where you can never forget it."},
	])
	await _mark_arm()
	await DialogueSystem.start([
		{"speaker": "", "text": "A hot line burns around your forearm. A six-pointed star — almost familiar, arranged wrong — closes into a sigil."},
		{"speaker": "Baal", "text": "Stand. Go to your warm house. Live the life you begged for. I will be there whenever it hurts."},
	])
	await _bow_down(idol_node)


func _mark_arm() -> void:
	# The mark is a persistent story prop shown in the ending; the first-person
	# camera gets a brief red-gold flash as the covenant closes.
	GameState.set_flag("baal_marked_arm")
	AudioManager.play_sfx("crash", -10.0, 1.8)
	player.cam_roll_offset = 0.18
	await wait(0.2)
	player.cam_roll_offset = 0.0


func _dim_idol(idol_node: Node3D) -> void:
	AudioManager.play_sfx("rumble", -18.0, 1.4)
	_idol_conversation_active = false
	for mi in idol_node.find_children("*", "MeshInstance3D", true):
		mi.material_override = ProcMat.dark_stone()


func _bow_down(idol_node: Node3D) -> void:
	Subtitles.hide_line()
	# The moment the covenant closes, the world drains to grey and slows down.
	ScreenEffects.begin_covenant_freeze(1.6, 0.35)
	await SceneRouter.fade_out_async(1.4)
	get_tree().change_scene_to_file(GameState.CHAPTERS["lost"])


# ---------------------------------------------------------- church arrival --

func _church_arrival() -> void:
	var approach := make_trigger(Vector3(12, 5, 8), Vector3(0, 1, -286))
	await approach.triggered
	player.frozen = true
	AudioManager.play_sfx("bell", -7.0, 0.58)
	await DialogueSystem.start([
		{"speaker": "", "text": "The church rises through the trees. The hymns are no longer distant; they fill the road."},
		{"speaker": "", "text": "Behind you, the gold statue has turned its head toward the road. Ahead, the church waits."},
	])
	player.frozen = false
	_church_door = make_interactable("Open the church doors", Vector3(0, 1.5, -303.0), Vector3(4, 3, 2),
			func(_p: Node) -> void: _enter_church())
	await _church_door.interacted


func _enter_church() -> void:
	if not is_instance_valid(_church_door):
		return
	_church_door.monitoring = false
	player.frozen = true
	_church_hymn_stopped = true
	AudioManager.stop_music(1.0)
	AudioManager.play_sfx("bell", -5.0, 0.48)
	await SceneRouter.fade_out_async(0.8)
	church.queue_free()
	if is_instance_valid(church_light):
		church_light.queue_free()
	await get_tree().process_frame
	_build_empty_orthodox_church()
	await SceneRouter.fade_in_async(1.4)
	await DialogueSystem.start([
		{"speaker": "", "text": "The doors open. The singing stops so completely that your ears ring."},
		{"speaker": "", "text": "An Orthodox church stands inside: icons, candles, carved wood, and not one human soul."},
		{"speaker": "", "text": "The candles burn without drafts. The dust lies undisturbed. This is not abandonment. It is divine work."},
		{"speaker": "", "text": "In the middle of the nave, the Icon of Christ waits beneath a single shaft of light."},
	])
	player.frozen = false
	_icon_interactable = make_interactable("Pray before the Icon of Christ", Vector3(0, 1.5, -324.0), Vector3(3, 3, 2),
			func(_p: Node) -> void: _pray_before_icon())


func _build_empty_orthodox_church() -> void:
	_church_interior = Node3D.new()
	add_child(_church_interior)
	_church_interior.position = Vector3(0, 0, -315)
	ForestBuilder.solid_box(_church_interior, Vector3(0, -0.1, 0), Vector3(12, 0.2, 24), ProcMat.wood())
	var stone := ProcMat.stone()
	ForestBuilder.solid_box(_church_interior, Vector3(-6, 3.5, 0), Vector3(0.5, 7, 24), stone)
	ForestBuilder.solid_box(_church_interior, Vector3(6, 3.5, 0), Vector3(0.5, 7, 24), stone)
	ForestBuilder.solid_box(_church_interior, Vector3(0, 3.5, -12), Vector3(12, 7, 0.5), stone)
	ForestBuilder.solid_box(_church_interior, Vector3(0, 7.0, 0), Vector3(12, 0.4, 24), ProcMat.dark_stone())
	# Iconostasis and altar.
	ForestBuilder.solid_box(_church_interior, Vector3(0, 2.1, -7.0), Vector3(9, 4.2, 0.25), ProcMat.wood())
	ForestBuilder.solid_box(_church_interior, Vector3(0, 0.55, -9.0), Vector3(3.4, 1.1, 1.3), stone)
	var icon_frame := ForestBuilder.box(_church_interior, Vector3(0, 2.5, -9.65), Vector3(2.0, 2.8, 0.18), ProcMat.gold())
	var icon := ForestBuilder.box(_church_interior, Vector3(0, 2.5, -9.52), Vector3(1.6, 2.4, 0.08), ProcMat.holy_light())
	icon.name = "IconOfChrist"
	var cross := ForestBuilder.box(_church_interior, Vector3(0, 5.8, -9.5), Vector3(0.45, 2.0, 0.15), ProcMat.gold())
	ForestBuilder.box(_church_interior, Vector3(0, 6.3, -9.5), Vector3(1.5, 0.4, 0.15), ProcMat.gold())
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.9, 0.65)
	light.light_energy = 4.0
	light.omni_range = 14.0
	light.position = Vector3(0, 3.5, -9.0)
	_church_interior.add_child(light)
	# Empty pews make the absence visible.
	for row in 5:
		for side in [-1.0, 1.0]:
			ForestBuilder.solid_box(_church_interior, Vector3(side * 2.5, 0.5, -1.0 - row * 2.2), Vector3(3.0, 1.0, 0.8), ProcMat.wood())
	for x in [-2.0, -1.2, -0.4, 0.4, 1.2, 2.0]:
		var candle := FlickerLight.new()
		candle.light_color = Color(1.0, 0.72, 0.35)
		candle.light_energy = 1.0
		candle.omni_range = 4.0
		candle.position = Vector3(x, 1.1, -8.6)
		_church_interior.add_child(candle)
	ForestBuilder.particles(_church_interior, Vector3(0, 3.5, -5), Vector3(5, 3, 8), Color(1, 0.85, 0.55, 0.1), 45, 0.03, 0.06)
	player.global_position = Vector3(0, 0.15, -302)
	player.set_pitch(0.0)


func _pray_before_icon() -> void:
	player.frozen = true
	var prayers: Array[String] = [
		"Lord Jesus Christ, Son of God, have mercy on me, a sinner.",
		"Most holy Theotokos, save us.",
		"O God, cleanse me, a sinner, and have mercy upon me.",
		"Into Thy hands, O Lord, I commend my spirit.",
		"Glory to Thee, our God; glory to Thee.",
	]
	var prayer: String = prayers.pick_random()
	GameState.set_flag("prayed_before_icon")
	await DialogueSystem.start([
		{"speaker": "", "text": "You kneel before the Icon. The church remains empty, but you are not alone."},
		{"speaker": "You", "text": prayer},
		{"speaker": "", "text": "The flame before Christ leans toward you though the air is still."},
	])
	player.frozen = false
	var exit := make_interactable("Leave the church", Vector3(0, 1.5, -302.0), Vector3(4, 3, 2),
			func(_p: Node) -> void: _leave_church())
	await exit.interacted


func _leave_church() -> void:
	if is_instance_valid(_icon_interactable):
		_icon_interactable.monitoring = false
	player.frozen = true
	await DialogueSystem.start([{"speaker": "", "text": "You step back through the doors. The bells are quiet now."}])
	await _abbot_aid()


func _abbot_aid() -> void:
	_abbot = NPC.new(1.75, Color(0.35, 0.28, 0.18))
	add_child(_abbot)
	_abbot.position = Vector3(2.0, 0.1, -300.0)
	await DialogueSystem.start([
		{"speaker": "Abbot", "text": "Peace be with you, child. I saw you come out, though I heard no door."},
		{"speaker": "Abbot", "text": "Come. Food first. Then bandages. There is a room where you may rest."},
	])
	await _show_aid_props()
	await DialogueSystem.start([
		{"speaker": "", "text": "The abbot gives you bread, water, clean bandages, and a narrow bed beneath a painted icon."},
		{"speaker": "Abbot", "text": "When you wake, use the telephone in the hall. Someone will come for you."},
	])
	await _telephone_cutscene()


func _show_aid_props() -> void:
	ForestBuilder.solid_box(self, Vector3(2.0, 0.45, -302.0), Vector3(1.2, 0.4, 0.6), ProcMat.wood())
	ForestBuilder.box(self, Vector3(2.0, 0.75, -302.0), Vector3(0.6, 0.12, 0.3), ProcMat.flat(Color(0.65, 0.48, 0.22)))
	ForestBuilder.box(self, Vector3(2.0, 0.8, -301.5), Vector3(0.15, 0.18, 0.5), ProcMat.flat(Color(0.9, 0.9, 0.86)))
	await wait(1.0)


func _telephone_cutscene() -> void:
	player.frozen = true
	await SceneRouter.fade_out_async(1.2)
	await wait(1.0)
	AudioManager.play_sfx("bell", -18.0, 1.5)
	await SceneRouter.fade_in_async(1.0)
	await DialogueSystem.start([
		{"speaker": "", "text": "Later, wrapped in a borrowed blanket, you lift the black telephone receiver."},
		{"speaker": "You", "text": "Hello? I need help. I'm at a church in the forest. Please send someone."},
		{"speaker": "Dispatcher", "text": "Can you tell me the road name?"},
		{"speaker": "You", "text": "I... I don't know. There was a statue. The bells. An empty church."},
		{"speaker": "Dispatcher", "text": "Stay on the line. We have your location. Someone is coming."},
		{"speaker": "", "text": "You look toward the nave. The Icon is gone. In its place: a small patch of morning light."},
	])
	GameState.set_flag("abbot_helped")
	GameState.set_flag("called_for_help")
	SaveSystem.delete_save()
	GameState.current_chapter = "boot"
	await say_wait("You put the receiver down. For the first time tonight, you wait without fear.", 4.0)
	SceneRouter.set_fade_color(Color.BLACK)
	SceneRouter.goto_scene("res://scenes/boot/boot.tscn", 1.5, 0.0)


# ---------------------------------------------------------- stage three -----

## The old man's temptation walk: he begs company, the forest darkens as you
## go with him, and the Woman of Light banishes him before the noose vision.
func _old_man_temptation() -> void:
	var meet_zone := make_trigger(Vector3(10, 4, 4), Vector3(0, 1, -200))
	await meet_zone.triggered

	old_man = NPC.new(1.5, Color(0.32, 0.31, 0.33))
	add_child(old_man)
	old_man.position = Vector3(0.4, 0.1, -206)
	old_man.rotation.y = deg_to_rad(180)

	player.frozen = true
	await DialogueSystem.start([
		{"speaker": "", "text": "He stands in the middle of the trail like he grew there. Frost on his beard. No breath-fog."},
		{"speaker": "Old Man", "text": "Please... please, just a moment of your time."},
		{"speaker": "Old Man", "text": "I cannot walk this road alone anymore. You are going my way — walk with me. That is all I ask."},
		{"speaker": "Old Man", "text": "Just until it gets light. I am so tired of hearing only my own footsteps."},
	])
	player.frozen = false
	old_man.follow(player, 2.0)

	# Capture the forest's ambience so it can be restored once the vision ends.
	var restore_fog := env.environment.fog_density
	var restore_ambient := env.environment.ambient_light_energy
	var restore_moon := moon.light_energy

	# The world darkens as they walk.
	var tw := create_tween()
	tw.tween_property(env.environment, "fog_density", 0.095, 50.0).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(env.environment, "ambient_light_energy", 0.05, 50.0)
	tw.parallel().tween_property(moon, "light_energy", 0.04, 50.0)

	_dark_walk_chatter()

	var deep_zone := make_trigger(Vector3(12, 5, 4), Vector3(0, 1, -262))
	await deep_zone.triggered

	# The Woman of Light.
	woman = NPC.new(1.85, Color(1, 1, 1), true)
	add_child(woman)
	woman.position = Vector3(0, 0.1, -274)
	AudioManager.play_sfx("bell", -6.0)

	player.frozen = true
	await DialogueSystem.start([
		{"speaker": "The Woman", "text": "Leave him alone. Go. Now."},
		{"speaker": "", "text": "The old man shrieks — a sound like tearing paper — and is swallowed by the dark."},
	])
	old_man.walk_to(old_man.global_position + Vector3(-20, 0, 30), 9.0)
	await wait(1.2)
	old_man.visible = false
	if is_instance_valid(old_man):
		old_man.queue_free()

	await DialogueSystem.start([
		{"speaker": "The Woman", "text": "Do you know where you are?"},
		{"speaker": "The Woman", "text": "Look around you. Wake up."},
		{"speaker": "The Woman", "text": "Lord have mercy — WAKE UP!"},
	])
	if is_instance_valid(woman):
		woman.queue_free()

	Subtitles.hide_line()
	await SceneRouter.fade_out_async(0.6)
	await _noose_vision()
	# Restore the forest's ambience back to what it was before the darkening.
	var restore_tw := create_tween()
	restore_tw.tween_property(env.environment, "fog_density", restore_fog, 3.0).set_trans(Tween.TRANS_SINE)
	restore_tw.parallel().tween_property(env.environment, "ambient_light_energy", restore_ambient, 3.0)
	restore_tw.parallel().tween_property(moon, "light_energy", restore_moon, 3.0)
	await wait(3.2)


func _dark_walk_chatter() -> void:
	var lines := [
		"Cold, isn't it?",
		"When I was young, these woods sang at night. I had someone to listen with.",
		"Are you tired? You look tired. Rest is easier when someone else keeps watch.",
		"Just a little farther now. Together, yes?",
	]
	var z_steps := [40.0, 90.0, 140.0, 190.0]
	for i in lines.size():
		var target_z := -(210.0 + float(z_steps[i]) * 0.2)
		while is_instance_valid(player) and player.global_position.z > target_z and is_inside_tree():
			await get_tree().process_frame
		if not is_inside_tree():
			return
		if is_instance_valid(old_man) and old_man.visible:
			Subtitles.show_line("[Old Man]  " + lines[i], 3.6)
			AudioManager.play_sfx("creak", -26.0, 1.2)


# ----------------------------------------------------------- wake-up scene --

## A noose/attic nightmare vision, entered mid-walk and left the same way:
## the forest is never torn down, only set aside far below the vision room,
## and the player returns to exactly where and how they left it.
func _noose_vision() -> void:
	var restore_pos := player.global_position
	var restore_yaw := player.rotation.y

	var room := Node3D.new()
	add_child(room)
	# Offset far from the forest so nothing here visually or physically
	# overlaps it; the room's own child geometry below keeps its original
	# local coordinates and rides along with this offset.
	room.position = Vector3(0, 500, 0)
	var wall_mat := ProcMat.flat(Color(0.09, 0.07, 0.055))
	ForestBuilder.solid_box(room, Vector3(0, -0.15, 0), Vector3(6.5, 0.3, 6.5), ProcMat.flat(Color(0.13, 0.1, 0.07)))
	ForestBuilder.solid_box(room, Vector3(0, 1.5, -3.2), Vector3(6.5, 3.0, 0.2), wall_mat)
	ForestBuilder.solid_box(room, Vector3(0, 1.5, 3.2), Vector3(6.5, 3.0, 0.2), wall_mat)
	ForestBuilder.solid_box(room, Vector3(-3.2, 1.5, 0), Vector3(0.2, 3.0, 6.5), wall_mat)
	ForestBuilder.solid_box(room, Vector3(3.2, 1.5, 0), Vector3(0.2, 3.0, 6.5), wall_mat)
	# Beam + rope + noose.
	ForestBuilder.box(room, Vector3(0, 3.15, 0), Vector3(6.0, 0.25, 0.3), ProcMat.wood())
	ForestBuilder.box(room, Vector3(0, 2.75, 0), Vector3(0.04, 0.7, 0.04), ProcMat.flat(Color(0.5, 0.44, 0.36)))
	var noose := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.1
	torus.outer_radius = 0.14
	noose.mesh = torus
	noose.position = Vector3(0, 1.72, 0)
	noose.material_override = ProcMat.flat(Color(0.5, 0.44, 0.36))
	room.add_child(noose)
	# Kicked-over stool.
	var stool := ForestBuilder.solid_box(room, Vector3(0.55, 0.25, 0.8), Vector3(0.45, 0.5, 0.45), ProcMat.wood())
	stool.rotation_degrees = Vector3(78.0, 40.0, 0.0)
	# Faint moonlight through a slit window.
	var moon_beam := SpotLight3D.new()
	moon_beam.light_color = Color(0.6, 0.68, 0.95)
	moon_beam.light_energy = 2.0
	moon_beam.spot_range = 14.0
	moon_beam.spot_angle = 28.0
	moon_beam.position = Vector3(2.4, 2.8, -2.6)
	moon_beam.rotation_degrees = Vector3(-38, 40, 0)
	room.add_child(moon_beam)
	ForestBuilder.particles(room, Vector3(0, 1.8, 0), Vector3(2.5, 1.4, 2.5),
			Color(0.7, 0.7, 0.8, 0.25), 40, 0.03, 0.08)

	# Player hanging: feet off the floor, swaying. (Room floor sits at world
	# y=500 per room.position above; this is that floor's local-height analog.)
	player.global_position = Vector3(0, 500.12, 0)
	player.frozen = true
	player.set_pitch(-38.0)
	var sway := create_tween().set_loops()
	sway.tween_property(player, "cam_roll_offset", -0.07, 1.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	sway.tween_property(player, "cam_roll_offset", 0.07, 1.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	AudioManager.stop_music(0.5)
	AudioManager.play_sfx("creak", -14.0)
	await SceneRouter.fade_in_async(2.6)
	AudioManager.play_music("heartbeat", -10.0)

	await say_wait("Your feet dangle. The rope bites.", 3.6)
	await say_wait("The stool lies on its side, kicked away.", 3.4)
	await say_wait("But you were walking. You were JUST walking.", 3.6)
	await say_wait("(Press E to pull yourself free)", 3.4)

	# NOTE: these two interactables are added via make_interactable(), which
	# parents them to this chapter node (not to `room`) and positions them in
	# world space — so unlike the room's own child geometry above, their
	# positions must add the room's Vector3(0, 500, 0) offset explicitly to
	# line up with where the geometry actually sits.
	var free_zone := make_interactable("Pull yourself free", Vector3(0, 501.4, 0.2), Vector3(1.2, 1.6, 1.2),
			func(_p: Node) -> void: _break_free(sway))
	await free_zone.interacted
	free_zone.queue_free()

	# _break_free() has just kicked off a brief gliding fall -- the same skill
	# the player learned escaping the tower in Path 2, paying off again here as
	# the disorientation of the vision. Wait one frame first so the
	# interactable's action (queued after the `interacted` signal above) has
	# actually run and set player.gliding before we check it.
	await get_tree().process_frame
	while is_instance_valid(player) and player.gliding:
		await get_tree().process_frame
	if is_instance_valid(player):
		player.gliding = false

	player.global_position.y = 500.05
	await SceneRouter.fade_in_async(0.8)
	await say_wait("Air. Sweet, stupid air.", 3.2)
	await say_wait("The light is gone. You are alone in an empty room that smells of dust and rope.", 4.4)

	make_interactable("Leave the attic", Vector3(0, 501.2, -2.9), Vector3(2, 2.4, 0.8),
			func(_p: Node) -> void:
				GameState.set_flag("survived_noose_vision")
				room.queue_free()
				player.global_position = restore_pos
				player.rotation.y = restore_yaw
				player.set_pitch(0.0)
				SceneRouter.fade_in_async(0.8))


func _break_free(sway: Tween) -> void:
	sway.kill()
	AudioManager.play_sfx("whip", -6.0)
	AudioManager.play_sfx("crash", -14.0, 1.6)
	player.cam_roll_offset = 0.0
	player.set_pitch(0.0)
	# The rope gives way and the floor drops out from under the vision: a
	# short, disorienting glide instead of an instant stop, reusing the same
	# gliding fall the player learned escaping the tower in Path 2.
	player.gliding = true
	player.velocity = Vector3(0, 2.6, 1.0)
	player.frozen = false
