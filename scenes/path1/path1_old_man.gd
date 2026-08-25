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
var _idol_conversation_active := false
var _bell_elapsed := 0.0
var woman: NPC
var _world_root: Node3D


func _ready() -> void:
	AudioManager.play_music("wind", -10.0)
	_build_world()
	_run()


func _build_world() -> void:
	_world_root = Node3D.new()
	add_child(_world_root)

	env = ForestBuilder.night_environment(_world_root, 0.05, 0.14)
	moon = ForestBuilder.moonlight(_world_root, 0.16)
	ForestBuilder.ground(_world_root)
	ForestBuilder.trail(_world_root, 380.0)
	ForestBuilder.scatter_trees(_world_root, 400.0, 5.5, 2.2, 133)
	# The church is the visible destination: bells guide the player through fog.
	church = Node3D.new()
	_world_root.add_child(church)
	church.position = Vector3(0, 0, -315)
	ForestBuilder.solid_box(church, Vector3(0, 4.0, 0), Vector3(14, 8, 22), ProcMat.stone())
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
	if idol_head != null and _idol_conversation_active and is_instance_valid(player):
		var direction := (player.global_position + Vector3(0, 1.7, 0)) - idol_head.global_position
		if direction.length() > 0.1:
			var desired := atan2(direction.x, direction.z)
			idol_head.global_rotation.y = lerp_angle(idol_head.global_rotation.y, desired, 0.12)


func _run() -> void:
	await SceneRouter.fade_in_async(2.0)
	await _angel_encounter()
	await _idol_encounter()
	# The surviving route continues toward the bell-lit church. The older
	# Old-Man/noose sequence remains available for a later chapter expansion.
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
	await wait(0.8)
	await DialogueSystem.start([
		{"speaker": "The Light", "text": "Keep walking, traveler. The way is longer than the dark."},
		{"speaker": "The Light", "text": "Whatever you meet on this road — speak with no one. Touch nothing. Not everything here wants you home."},
		{"speaker": "", "text": "The light folds into the mist and is gone."},
	])
	AudioManager.play_sfx("bell", -12.0, 1.3)
	angel.visible = false
	player.frozen = false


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
		{"speaker": "The Idol", "text": "Well, well. A pilgrim, all bones and mud. Come closer, little one. Gold does not bite."},
		{"speaker": "The Idol", "text": "You seek a way through this forest. I know a shortcut. I ask such a little thing in return."},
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
	await SceneRouter.fade_out_async(1.4)
	get_tree().change_scene_to_file(GameState.CHAPTERS["lost"])


# ---------------------------------------------------------- church arrival --

func _church_arrival() -> void:
	var approach := make_trigger(Vector3(12, 5, 8), Vector3(0, 1, -286))
	await approach.triggered
	player.frozen = true
	AudioManager.play_sfx("bell", -7.0, 0.58)
	await DialogueSystem.start([
		{"speaker": "", "text": "The church rises through the trees. Its doors are dark, but the bells are awake."},
		{"speaker": "", "text": "Behind you, the gold statue has turned its head toward the road. Ahead, the church waits."},
	])
	player.frozen = false
	var door := make_interactable("Enter the church", Vector3(0, 1.5, -303.0), Vector3(4, 3, 2),
			func(_p: Node) -> void: _enter_church())
	await door.interacted


func _enter_church() -> void:
	player.frozen = true
	await SceneRouter.fade_out_async(0.8)
	AudioManager.play_sfx("bell", -5.0, 0.48)
	await DialogueSystem.start([
		{"speaker": "", "text": "The doors open onto darkness. Somewhere inside, a candle catches."},
		{"speaker": "", "text": "Whatever comes next, you did not kneel to the thing that followed you."},
	])
	GameState.set_flag("reached_church")
	checkpoint("ending")
	GameState.go_to_chapter("ending")


# ---------------------------------------------------------- stage three -----

func _old_man_sequence() -> String:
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
	])
	player.frozen = false
	old_man.follow(player, 2.0)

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

	await DialogueSystem.start([
		{"speaker": "The Woman", "text": "Do you know where you are?"},
		{"speaker": "The Woman", "text": "Look around you. Wake up."},
		{"speaker": "The Woman", "text": "Lord have mercy — WAKE UP!"},
	])

	Subtitles.hide_line()
	await SceneRouter.fade_out_async(0.15)
	return "wake_up"


func _dark_walk_chatter() -> void:
	var lines := [
		"Cold, isn't it?",
		"When I was young, these woods sang at night.",
		"Are you tired? You look tired.",
		"Just a little farther now. Together, yes?",
	]
	var z_steps := [40.0, 90.0, 140.0, 190.0]
	for i in lines.size():
		var target_z := -(210.0 + float(z_steps[i]) * 0.2)
		while is_instance_valid(player) and player.global_position.z > target_z and is_inside_tree():
			await get_tree().process_frame
		if not is_inside_tree():
			return
		if old_man != null and old_man.visible:
			Subtitles.show_line("[Old Man]  " + lines[i], 3.6)
			AudioManager.play_sfx("creak", -26.0, 1.2)


# ----------------------------------------------------------- wake-up scene --

func _wake_up_scene() -> void:
	# Tear down the forest; build the attic.
	_world_root.queue_free()

	var room := Node3D.new()
	add_child(room)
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

	# Player hanging: feet off the floor, swaying.
	player.global_position = Vector3(0, 0.12, 0)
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

	var free_zone := make_interactable("Pull yourself free", Vector3(0, 1.4, 0.2), Vector3(1.2, 1.6, 1.2),
			func(_p: Node) -> void: _break_free(sway))
	await free_zone.interacted
	free_zone.queue_free()

	player.global_position.y = 0.05
	await SceneRouter.fade_in_async(0.8)
	await say_wait("Air. Sweet, stupid air.", 3.2)
	await say_wait("The light is gone. You are alone in an empty room that smells of dust and rope.", 4.4)

	make_interactable("Leave the attic", Vector3(0, 1.2, -2.9), Vector3(2, 2.4, 0.8),
			func(_p: Node) -> void:
				checkpoint("ending")
				GameState.go_to_chapter("ending"))


func _break_free(sway: Tween) -> void:
	sway.kill()
	AudioManager.play_sfx("whip", -6.0)
	AudioManager.play_sfx("crash", -14.0, 1.6)
	player.cam_roll_offset = 0.0
	player.set_pitch(0.0)
	player.velocity = Vector3.ZERO
	player.frozen = false
