extends ChapterBase
## Prologue, part 2: waking in the wreck. Starts fully black, muffled sounds,
## tilted camera; ends with the player limping onto the forest road.

var env: WorldEnvironment


func _ready() -> void:
	SceneRouter.force_black()
	AudioManager.play_music("wind", -12.0)
	_build_world()
	_run()


func _build_world() -> void:
	env = ForestBuilder.night_environment(self, 0.04, 0.18)
	ForestBuilder.moonlight(self, 0.22)
	ForestBuilder.ground(self)
	ForestBuilder.road(self, 340.0, 7.0)
	ForestBuilder.scatter_trees(self, 360.0, 4.2, 2.6, 888)
	ForestBuilder.wrecked_car(self, Vector3(1.4, 0.05, -2.0), 24.0)

	player = spawn_player(Vector3(0.9, 0.35, -0.4), 8.0, 1.0)
	player.frozen = true
	player.cam_roll_offset = 0.55
	player.set_pitch(-12.0)


func _run() -> void:
	await wait(2.2)
	AudioManager.play_sfx("rumble", -22.0)
	say("...cold.", 2.6)
	await wait(3.2)
	say("Where... am I?", 2.8)
	await wait(2.0)
	await SceneRouter.fade_in_async(3.2)
	await wait(1.2)
	say("The windshield is gone. The forest is looking in.", 4.2)
	await wait(4.8)
	say("Get out. Get OUT.", 2.6)
	await wait(3.0)

	# Crawl free (brief blackout covers the repositioning).
	await SceneRouter.fade_out_async(0.35)
	player.global_position = Vector3(3.4, 0.15, 1.2)
	player.rotation.y = deg_to_rad(-20)
	var tw := create_tween()
	tw.tween_property(player, "cam_roll_offset", 0.0, 1.2)
	player.set_pitch(0.0)
	await SceneRouter.fade_in_async(0.5)

	player.frozen = false
	checkpoint("forest_limp")
	say("Follow the road. Find help.", 4.0)

	var exit_zone := make_trigger(Vector3(10, 5, 4), Vector3(0, 1, -26))
	await exit_zone.triggered
	GameState.set_flag("crash_survived")
	GameState.go_to_chapter("forest_limp")
