extends ChapterBase
## The Ending: the forest thins, lights appear, and help is found — help that
## insists none of it was real. The player answers; the theme resolves.

var env: WorldEnvironment
var doctor: NPC
var _outdoor_root: Node3D


func _ready() -> void:
	AudioManager.play_music("wind", -12.0)
	_build_world()
	_run()


func _build_world() -> void:
	_outdoor_root = Node3D.new()
	add_child(_outdoor_root)
	env = ForestBuilder.night_environment(_outdoor_root, 0.03, 0.22)
	ForestBuilder.moonlight(_outdoor_root, 0.28)
	ForestBuilder.ground(_outdoor_root)
	ForestBuilder.trail(_outdoor_root, 120.0)
	ForestBuilder.trail_curbs(_outdoor_root, 120.0)
	ForestBuilder.trail_markers(_outdoor_root, 120.0, 2.6, 18.0, 504)
	ForestBuilder.scatter_trees(_outdoor_root, 140.0, 3.6, 2.6, 2024)

	player = spawn_player(Vector3(0, 0.15, 4), 0.0, 0.25)

	# Distant village glow at the end of the trail.
	for i in 12:
		var wx := randf_range(-24.0, 24.0)
		var wz := randf_range(-130.0, -95.0)
		var win := ForestBuilder.box(_outdoor_root, Vector3(wx, randf_range(1.5, 5.0), wz),
				Vector3(0.8, 1.0, 0.08), ProcMat.emissive(Color(1.0, 0.85, 0.55), 2.0))
		win.visibility_range_end = 200.0
	# Hospital block with a lit cross.
	ForestBuilder.solid_box(_outdoor_root, Vector3(0, 6.0, -142), Vector3(18, 12, 10),
			ProcMat.flat(Color(0.16, 0.17, 0.19)))
	var cross_v := ForestBuilder.box(_outdoor_root, Vector3(0, 9.5, -136.9), Vector3(0.8, 3.2, 0.15),
			ProcMat.emissive(Color(1.0, 1.0, 1.0), 3.0))
	cross_v.visibility_range_end = 250.0
	var cross_h := ForestBuilder.box(_outdoor_root, Vector3(0, 9.9, -136.9), Vector3(2.2, 0.8, 0.15),
			ProcMat.emissive(Color(1.0, 1.0, 1.0), 3.0))
	cross_h.visibility_range_end = 250.0

	make_trigger(Vector3(8, 5, 4), Vector3(0, 1, -120))


func _run() -> void:
	await SceneRouter.fade_in_async(2.2)
	await say_wait("The trees give up. Streetlights. A building with its lights on.", 4.4)

	while is_instance_valid(player) and not _at_hospital_door() and is_inside_tree():
		await get_tree().process_frame
	if not is_inside_tree() or player == null:
		return
	await _hospital_scene()


func _at_hospital_door() -> bool:
	return player.global_position.z < -133.0


func _hospital_scene() -> void:
	# White-out transition into the room.
	SceneRouter.set_fade_color(Color.WHITE)
	AudioManager.stop_music(1.2)
	await SceneRouter.fade_out_async(1.8)

	_outdoor_root.queue_free()
	env.environment.fog_density = 0.0
	env.environment.background_color = Color(0.06, 0.06, 0.07)

	var wall_mat := ProcMat.flat(Color(0.62, 0.63, 0.66))
	ForestBuilder.solid_box(self, Vector3(0, -0.05, 0), Vector3(7, 0.1, 7), ProcMat.flat(Color(0.45, 0.47, 0.5)))
	ForestBuilder.solid_box(self, Vector3(0, 1.6, -3.5), Vector3(7, 3.2, 0.15), wall_mat)
	ForestBuilder.solid_box(self, Vector3(0, 1.6, 3.5), Vector3(7, 3.2, 0.15), wall_mat)
	ForestBuilder.solid_box(self, Vector3(-3.5, 1.6, 0), Vector3(0.15, 3.2, 7), wall_mat)
	ForestBuilder.solid_box(self, Vector3(3.5, 1.6, 0), Vector3(0.15, 3.2, 7), wall_mat)
	var ceil_light := OmniLight3D.new()
	ceil_light.light_color = Color(0.95, 0.97, 1.0)
	ceil_light.light_energy = 1.6
	ceil_light.omni_range = 9.0
	ceil_light.position = Vector3(0, 2.9, 0)
	add_child(ceil_light)
	# Window with night behind it.
	ForestBuilder.box(self, Vector3(-2.2, 1.7, -3.42), Vector3(1.8, 1.4, 0.06),
			ProcMat.emissive(Color(0.25, 0.32, 0.5), 1.2))
	# Bed.
	ForestBuilder.solid_box(self, Vector3(1.6, 0.45, -1.2), Vector3(2.2, 0.6, 1.0), ProcMat.flat(Color(0.75, 0.76, 0.8)))
	ForestBuilder.box(self, Vector3(1.6, 0.82, -1.2), Vector3(2.0, 0.18, 0.9), ProcMat.flat(Color(0.85, 0.86, 0.88)))

	player.global_position = Vector3(1.6, 0.95, -1.2)
	player.rotation.y = deg_to_rad(90)
	player.set_pitch(24.0)
	player.frozen = true

	doctor = NPC.new(1.75, Color(0.82, 0.84, 0.86))
	add_child(doctor)
	doctor.position = Vector3(-0.4, 0.05, -1.2)
	doctor.rotation.y = deg_to_rad(-90)

	AudioManager.play_music("drone", -14.0)
	await SceneRouter.fade_in_async(1.8)

	await DialogueSystem.start([
		{"speaker": "Doctor", "text": "Ah — you're awake. You gave everyone a scare."},
		{"speaker": "Doctor", "text": "A trucker found you on the shoulder, almost a mile from your car. Hypothermia, a sprained ankle. Lucky, honestly."},
	])
	await DialogueSystem.start([
		{"speaker": "Doctor", "text": _path_specific_denial()},
	])

	await _path_specific_reflection()

	var choice: int = await DialogueSystem.ask("...", [
		"It was real. All of it.",
		"Then I must have dreamed it.",
		"I don't know what it was.",
	])

	if choice == 0:
		GameState.set_flag("claimed_real")
		await DialogueSystem.start([
			{"speaker": "Doctor", "text": "If you say so."},
			{"speaker": "Doctor", "text": "Whatever walked you out of those woods... it did a thorough job. Rest now."},
		])
	elif choice == 1:
		GameState.set_flag("called_it_dream")
		await DialogueSystem.start([
			{"speaker": "Doctor", "text": "Dreams like that leave marks. Yours is written all over your vitals."},
			{"speaker": "Doctor", "text": "Rest now. Whatever it was — you came back from it walking straighter."},
		])
	else:
		GameState.set_flag("uncertain_ending")
		await DialogueSystem.start([
			{"speaker": "Doctor", "text": "That's alright. You don't have to file it yet."},
			{"speaker": "Doctor", "text": "Some things only make sense years later, if ever. Rest now. The not-knowing can wait."},
		])

	await _resolution()


## Picks a denial line specific to whichever path the player actually walked,
## inferred from which path-only flags got set along the way.
func _path_specific_denial() -> String:
	var path3_flags := ["psalm_sung", "blessed_at_gate", "comforted_pilgrim_monastery",
			"prayed_over_pilgrim_monastery", "ignored_pilgrim_monastery"]
	var path2_flags := ["gave_alms_babel", "ignored_beggar_babel", "demanded_flint_babel",
			"forgave_thief_babel", "ignored_thief_babel", "cheered_babel_king",
			"silent_at_babel_king", "prayed_at_babel_king"]
	for flag in path3_flags:
		if GameState.get_flag(flag):
			return "There's no monastery out there, you know. No gate, no bell tower. We drove the ridge road twice — nothing but trees for forty miles."
	for flag in path2_flags:
		if GameState.get_flag(flag):
			return "There's no tower out there, you know. No plain, no king. We drove the ridge road twice — nothing but trees for forty miles."
	return "There's no church out there, you know. No statue, no icon. We drove the ridge road twice — nothing but trees for forty miles."


## A short, silent beat that recalls a choice from earlier in the run — the
## same doctor scene, but not quite the same for every player.
func _path_specific_reflection() -> void:
	if GameState.get_flag("psalm_sung"):
		await say_wait("You remember the candles going out, and relighting themselves. You don't mention it.", 4.4)
	elif GameState.get_flag("blessed_at_gate"):
		await say_wait("You remember a monk's hand over your head, and a peace that didn't belong to the forest.", 4.4)
	if GameState.get_flag("gave_alms_babel"):
		await say_wait("You think of the beggar's hand closing around what little you had. It felt like the only honest exchange in that whole valley.", 4.6)
	elif GameState.get_flag("ignored_beggar_babel"):
		await say_wait("You think of the beggar's hand, still raised, and wish you'd stopped.", 4.0)
	if GameState.get_flag("demanded_flint_babel"):
		await say_wait("You think of the thief's wrists, and the flint you demanded. You still don't know if it was justice.", 4.4)
	elif GameState.get_flag("forgave_thief_babel"):
		await say_wait("You think of the thief's face when you let him go. It was the lightest your chest felt all night.", 4.4)
	elif GameState.get_flag("ignored_thief_babel"):
		await say_wait("You think of the thief, and how you just kept walking. You still don't know why.", 4.0)
	if GameState.get_flag("cheered_babel_king"):
		await say_wait("You remember your own voice joining the crowd for the king. You're still deciding what that cost you.", 4.4)
	elif GameState.get_flag("silent_at_babel_king"):
		await say_wait("You remember standing silent while the crowd roared for the king. Nobody noticed. You did.", 4.2)
	elif GameState.get_flag("prayed_at_babel_king"):
		await say_wait("You remember praying instead of cheering, right there in the crowd. It felt like the only solid ground in the valley.", 4.6)
	if GameState.get_flag("comforted_pilgrim_monastery"):
		await say_wait("You remember the pilgrim's shoulders easing under your hand. Small thing. It didn't feel small.", 4.4)
	elif GameState.get_flag("prayed_over_pilgrim_monastery"):
		await say_wait("You remember praying over the pilgrim instead of speaking. The words felt like enough.", 4.2)
	elif GameState.get_flag("ignored_pilgrim_monastery"):
		await say_wait("You remember the pilgrim, and how you left them there. You still think about that.", 4.0)
	if GameState.get_flag("prayed_before_idol"):
		await say_wait("You remember the prayer that made the gold face flinch. You said it again, quietly, in the ambulance.", 4.4)
	if GameState.get_flag("shook_head_at_baal"):
		await say_wait("You remember just shaking your head at the statue. It felt small at the time. It wasn't.", 4.0)
	if GameState.get_flag("abbot_helped"):
		await say_wait("You remember bread, bandages, a narrow bed under a painted icon. Someone was there before anyone else could be.", 4.6)
	if GameState.get_flag("survived_noose_vision"):
		await say_wait("Some nights you still feel the rope. You don't explain it to anyone. You don't have to.", 4.2)
	if GameState.get_flag("prayed_again"):
		await say_wait("You remember picking the words back up after you'd dropped them. Nobody saw. You did.", 4.4)
	if GameState.get_flag("forsaken"):
		await say_wait("Somewhere back in the trees, you stopped whispering the words that healed you. You are only now noticing you never started again.", 4.8)


func _resolution() -> void:
	await SceneRouter.fade_out_async(2.5)
	Subtitles.hide_line()
	await say_wait("The falling was never the ending.", 4.0)
	await say_wait("Every tribulation was a hand under your arm, lifting.", 4.0)
	await say_wait("You fell. You rose. You will fall again — and rise again.", 4.2)
	if GameState.get_flag("forsaken"):
		await say_wait("Even the words you set down can be picked back up.", 4.0)
	await say_wait("Enara. Light. It was never far away. Only forgotten.", 4.4)
	SceneRouter.set_fade_color(Color.BLACK)

	checkpoint("ending")
	SaveSystem.delete_save()
	GameState.current_chapter = "boot"
	AudioManager.stop_music(1.0)
	SceneRouter.goto_scene("res://scenes/boot/boot.tscn", 1.0, 0.0)
