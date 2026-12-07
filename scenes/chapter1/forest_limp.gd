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
	ForestBuilder.trail_curbs(self, 300.0)
	ForestBuilder.trail_markers(self, 300.0, 2.6, 20.0, 501)
	ForestBuilder.scatter_trees(self, 320.0, 3.4, 2.3, 999)
	ForestBuilder.wrecked_car(self, Vector3(2.8, 0.05, -5.0), 28.0)

	player = spawn_player(Vector3(0, 0.15, 0), 0.0, 1.0)


## The core loop: QTEs every few seconds while _qte_on is true.
##
## Cadence and difficulty both drift with healing progress (see
## _qte_response_range / _qte_gap_range), a growing miss-streak scales the
## stumble's camera shake, and each prompt additionally waits for the player
## to have covered some ground since the last one, so pacing follows the
## player's own walking pace rather than pure wall-clock time.
func _qte_loop() -> void:
	await wait(7.0)
	var miss_streak := 0
	var last_prompt_pos := player.global_position.z if is_instance_valid(player) else 0.0
	while _qte_on and is_inside_tree():
		if not is_instance_valid(player):
			return
		var progress := clampf(float(_prayers) / float(HEAL_TARGET), 0.0, 1.0)
		var response_range := _qte_response_range(progress)
		var success: bool = await QTEManager.run_qte(
				randf_range(response_range.x, response_range.y), randf() < 0.3)
		if not _qte_on or not is_instance_valid(player):
			return
		if success:
			miss_streak = 0
			_prayers += 1
			GameState.prayers_said += 1
			say(PRAYERS[mini(_prayers - 1, PRAYERS.size() - 1)], 3.2)
			player.set_limp(maxf(0.0, 1.0 - 0.25 * float(_prayers)))
			if _prayers >= HEAL_TARGET:
				_on_healed()
				return
		else:
			miss_streak += 1
			player.stumble()
			player.shake(1.0 + 0.35 * mini(miss_streak, 3))
			if randf() < 0.35:
				say("Your knee buckles.", 1.8)
		var gap_range := _qte_gap_range(progress)
		await wait(randf_range(gap_range.x, gap_range.y))
		await _await_min_distance(last_prompt_pos, 10.0)
		if not _qte_on or not is_instance_valid(player):
			return
		last_prompt_pos = player.global_position.z


## Response-window range (seconds) for the current healing progress [0, 1]:
## shrinks from a forgiving 1.35-1.85s toward a tighter 1.0-1.4s as the
## player heals and grows complacent.
func _qte_response_range(progress: float) -> Vector2:
	return Vector2(lerpf(1.35, 1.0, progress), lerpf(1.85, 1.4, progress))


## Inter-prompt gap range (seconds) for the current healing progress [0, 1]:
## lengthens from 5.0-9.0s toward 7.0-11.0s, dramatizing the drift toward
## fewer and fewer prayers as healing progresses.
func _qte_gap_range(progress: float) -> Vector2:
	return Vector2(lerpf(5.0, 7.0, progress), lerpf(9.0, 11.0, progress))


## Waits (in addition to the time-based wait already elapsed) until the
## player has covered at least `min_distance` meters of forward travel since
## `from_z`, so QTE pacing tracks the player's own walking pace.
func _await_min_distance(from_z: float, min_distance: float) -> void:
	while is_instance_valid(player) and absf(player.global_position.z - from_z) < min_distance:
		await get_tree().process_frame


func _on_healed() -> void:
	var tw := create_tween()
	tw.tween_property(player, "limp_amount", 0.0, 4.0)
	await wait(2.5)
	say("The trembling stops. Your stride evens out.", 4.0)
	await wait(3.0)
	say("\"I'm feeling better already. Maybe I'll say one last prayer, and be done.\"", 4.6)
	# The abandonment beat, given a long stretch of ordinary, prayer-less
	# walking first — healed means "no longer needed", and the promise of
	# "one last prayer" quietly never gets kept... unless the player actually
	# keeps it, in which case the beat is delayed and softened rather than
	# skipped outright (it is the game's central thematic turn).
	await wait(20.0)
	var prayed_again := await _offer_one_last_prayer()
	if not _qte_on or not is_instance_valid(player):
		return

	if prayed_again:
		GameState.set_flag("prayed_again")
		say("The words come once more, unforced.", 3.6)
		await wait(30.0)
		say("But the next one doesn't come. And the one after that.", 4.0)
		await wait(5.0)
		GameState.times_forsaken += 1
		GameState.set_flag("forsaken")
		say("You made it further than most, alone. Still — you don't reach for the words now.", 4.5)
	else:
		await wait(23.0)
		GameState.times_forsaken += 1
		GameState.set_flag("forsaken")
		say("You made it this far alone. You don't need the words anymore.", 4.5)
	await wait(5.0)
	say("(The words feel far away now. Like a house you moved out of.)", 4.2)


## A single, quiet, easy-to-miss chance to pray once more before the healed
## player drifts fully into silence. No fanfare — a faint subtitle, then one
## ordinary QTE; missing it (or ignoring it) simply lets the forsaking beat
## proceed unchanged.
func _offer_one_last_prayer() -> bool:
	if not is_instance_valid(player):
		return false
	say("(One more, before it slips away...)", 2.2)
	await wait(1.0)
	if not is_instance_valid(player):
		return false
	return await QTEManager.run_qte(1.6, false)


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
