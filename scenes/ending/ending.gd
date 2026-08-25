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
	ForestBuilder.scatter_trees(_outdoor_root, 140.0, 7.0, 2.6, 2024)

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
		{"speaker": "Doctor", "text": "There's no town out there, you know. No tower, no monastery. We drove the ridge road twice — nothing but trees for forty miles."},
	])

	var choice: int = await DialogueSystem.ask("...", [
		"It was real. All of it.",
		"Then I must have dreamed it.",
	])

	if choice == 0:
		GameState.set_flag("claimed_real")
		await DialogueSystem.start([
			{"speaker": "Doctor", "text": "If you say so."},
			{"speaker": "Doctor", "text": "Whatever walked you out of those woods... it did a thorough job. Rest now."},
		])
	else:
		GameState.set_flag("called_it_dream")
		await DialogueSystem.start([
			{"speaker": "Doctor", "text": "Dreams like that leave marks. Yours is written all over your vitals."},
			{"speaker": "Doctor", "text": "Rest now. Whatever it was — you came back from it walking straighter."},
		])

	await _resolution()


func _resolution() -> void:
	await SceneRouter.fade_out_async(2.5)
	Subtitles.hide_line()
	await say_wait("The falling was never the ending.", 4.0)
	await say_wait("Every tribulation was a hand under your arm, lifting.", 4.0)
	await say_wait("You fell. You rose. You will fall again — and rise again.", 4.2)
	await say_wait("Enara. Light. It was never far away. Only forgotten.", 4.4)
	SceneRouter.set_fade_color(Color.BLACK)

	checkpoint("ending")
	SaveSystem.delete_save()
	GameState.current_chapter = "boot"
	AudioManager.stop_music(1.0)
	SceneRouter.goto_scene("res://scenes/boot/boot.tscn", 1.0, 0.0)
