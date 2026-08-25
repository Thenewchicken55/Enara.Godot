extends ChapterBase
## Chapter 1: Forest Limp. Every few seconds a quick-time event appears; hit it
## in time and the player whispers the Jesus Prayer and heals a little. After
## four prayers the pain is gone — and so is the praying.

const HEAL_TARGET := 4

const PRAYERS := [
	"\"Lord Jesus Christ, Son of God, have mercy on me, a sinner.\"",
	"\"Lord have mercy.\"",
	"\"Jesus, Son of David, have mercy on me.\"",
	"\"Lord Jesus Christ... have mercy on me.\"",
]

var env: WorldEnvironment
var _prayers := 0
var _qte_on := true


func _ready() -> void:
	AudioManager.play_music("wind", -10.0)
	_build_world()
	_qte_loop()
	_run()


func _build_world() -> void:
	env = ForestBuilder.night_environment(self, 0.042, 0.18)
	ForestBuilder.moonlight(self, 0.22)
	ForestBuilder.ground(self)
	ForestBuilder.trail(self, 300.0)
	ForestBuilder.scatter_trees(self, 320.0, 6.0, 2.3, 999)
	ForestBuilder.wrecked_car(self, Vector3(2.8, 0.05, -5.0), 28.0)

	player = spawn_player(Vector3(0, 0.15, 0), 0.0, 1.0)


## The core loop: QTEs every few seconds while _qte_on is true.
func _qte_loop() -> void:
	await wait(7.0)
	while _qte_on and is_inside_tree():
		if not is_instance_valid(player):
			return
		var success: bool = await QTEManager.run_qte(randf_range(1.35, 1.85), randf() < 0.3)
		if not _qte_on or not is_instance_valid(player):
			return
		if success:
			_prayers += 1
			GameState.prayers_said += 1
			say(PRAYERS[mini(_prayers - 1, PRAYERS.size() - 1)], 3.2)
			player.set_limp(maxf(0.0, 1.0 - 0.25 * float(_prayers)))
			if _prayers >= HEAL_TARGET:
				_on_healed()
				return
		else:
			player.stumble()
			if randf() < 0.35:
				say("Your knee buckles.", 1.8)
		await wait(randf_range(5.0, 9.0))


func _on_healed() -> void:
	var tw := create_tween()
	tw.tween_property(player, "limp_amount", 0.0, 4.0)
	await wait(2.5)
	say("The trembling stops. Your stride evens out.", 4.0)
	# The abandonment beat: healed means "no longer needed".
	await wait(14.0)
	GameState.times_forsaken += 1
	GameState.set_flag("forsaken")
	say("Strange... you haven't whispered anything in a while.", 4.2)
	await wait(4.8)
	say("You made it this far alone. You don't need the words anymore.", 4.5)
	await wait(5.0)
	say("(The words feel far away now. Like a house you moved out of.)", 4.2)


func _run() -> void:
	await SceneRouter.fade_in_async(1.8)
	await wait(1.0)
	say("Something hurts with every step.", 3.4)

	var abandon_zone := make_trigger(Vector3(10, 5, 4), Vector3(0, 1, -52))
	await abandon_zone.triggered

	var fork_zone := make_trigger(Vector3(12, 5, 4), Vector3(0, 1, -118))
	var fork_reached := false
	fork_zone.triggered.connect(func(_b: Node3D) -> void: fork_reached = true)
	while not fork_reached:
		await get_tree().process_frame

	checkpoint("the_fork")
	AudioManager.play_sfx("bell", -20.0, 0.6)
	await say_wait("Somewhere ahead, a bell.", 3.0)
	GameState.go_to_chapter("the_fork")
