extends ChapterBase
## Path 2: Tower of Babel. A valley town that has forgotten God, a tower that
## hasn't, a king who speaks every tongue — and the wind that ends it.

const TOWER_POS := Vector3(0, 0, -105)

var env: WorldEnvironment
var _slaves: Array[NPC] = []
var _babbling := false


func _ready() -> void:
	AudioManager.play_music("wind", -12.0)
	_build_world()
	_run()


func _build_world() -> void:
	env = ForestBuilder.night_environment(self, 0.03, 0.2, "path2")
	ForestBuilder.moonlight(self, 0.3)
	ForestBuilder.ground(self, Vector2(700, 700), Color(0.05, 0.055, 0.045), "hardpan")

	_build_town()
	_build_tower()
	# Ember/dust drift hanging over the tower and town — the valley's haze
	# made visible.
	ForestBuilder.particles(self, TOWER_POS + Vector3(0, 50, 0), Vector3(30, 55, 30), Color(0.82, 0.58, 0.28, 0.3), 60, 0.045, 0.35)

	player = spawn_player(Vector3(0, 0.15, 8), 0.0, 0.0)


func _build_town() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 555
	var house_mat := ProcMat.flat(Color(0.09, 0.08, 0.075))
	for i in 9:
		var z := -14.0 - float(i) * 6.0
		for side in [-1.0, 1.0]:
			if rng.randf() < 0.15:
				continue
			var h := rng.randf_range(3.5, 7.0)
			var w := rng.randf_range(3.0, 4.5)
			var house := ForestBuilder.solid_box(self,
					Vector3(side * (6.5 + w * 0.5), h * 0.5, z),
					Vector3(w, h, rng.randf_range(4.0, 5.5)), house_mat,
					rng.randf_range(-9.0, 9.0))
			house.rotation_degrees.z = rng.randf_range(-3.0, 3.0)
			# A dim window or two.
			var win := ForestBuilder.box(self,
					Vector3(side * (6.4 + w * 0.5) - side * (w * 0.5 + 0.02), h * 0.6, z),
					Vector3(0.06, 0.5, 0.5), ProcMat.emissive(Color(0.9, 0.6, 0.25), 1.4))
			win.visibility_range_end = 120.0

	# The slaves' haul road toward the tower.
	ForestBuilder.box(self, Vector3(0, 0.015, -75), Vector3(4.5, 0.05, 90), ProcMat.dirt_trail())

	_spawn_slave(Vector3(-2.5, 0.1, -40), Vector3(-2.5, 0.1, -70))
	_spawn_slave(Vector3(2.5, 0.1, -45), Vector3(2.5, 0.1, -78))
	_spawn_slave(Vector3(-3.0, 0.1, -60), Vector3(-3.0, 0.1, -85))


func _spawn_slave(pos: Vector3, far: Vector3) -> void:
	var slave := NPC.new(1.55, Color(0.24, 0.18, 0.13))
	add_child(slave)
	slave.position = pos
	slave.walk_speed = randf_range(0.9, 1.3)
	ForestBuilder.box(slave, Vector3(0, 1.15, 0.35), Vector3(0.7, 0.35, 0.45), ProcMat.dark_stone())
	_slaves.append(slave)
	_patrol(slave, pos, far)


func _patrol(npc: NPC, a: Vector3, b: Vector3) -> void:
	var flip := false
	while is_instance_valid(npc) and npc.is_inside_tree():
		await npc.walk_to(b if flip else a)
		flip = not flip


func _build_tower() -> void:
	var stone := ProcMat.dark_stone()
	# Tapered stacked tiers, ~112 m tall.
	var size := 26.0
	for tier in 8:
		ForestBuilder.solid_box(self,
				TOWER_POS + Vector3(0, float(tier) * 14.0 + 7.0, 0),
				Vector3(size, 14.0, size), stone)
		size *= 0.82
	var top_y := 112.0
	ForestBuilder.solid_box(self, TOWER_POS + Vector3(0, top_y + 0.5, 0),
			Vector3(14.0, 1.0, 14.0), stone)

	# External helical ramp built endpoint-exact: each segment spans exactly
	# from one rim point to the next, so there are no seams to trip on.
	var segs := 11
	var pts: Array[Vector3] = []
	for i in segs + 1:
		var ang := float(i) * deg_to_rad(32.0)
		pts.append(TOWER_POS + Vector3(sin(ang) * 32.0, 0.5 + float(i) * 10.0, cos(ang) * 32.0))
	for i in pts.size() - 1:
		_ramp_between(pts[i], pts[i + 1])
	_ramp_between(pts[pts.size() - 1], TOWER_POS + Vector3(0.0, top_y + 1.0, 6.0))


## One straight inclined slab whose top face runs from point a to point b.
func _ramp_between(a: Vector3, b: Vector3, width := 4.4) -> void:
	var d := b - a
	var horiz := Vector3(d.x, 0, d.z)
	var len_h := horiz.length()
	var yaw := rad_to_deg(atan2(horiz.x, horiz.z))
	# Positive X rotation dips local +Z, so invert to raise the far end.
	var pitch := -rad_to_deg(atan2(d.y, len_h))
	ForestBuilder.solid_box(self, (a + b) * 0.5 + Vector3(0, -0.18, 0),
			Vector3(width, 0.5, d.length() + 1.5), ProcMat.dark_stone(), yaw, pitch)


func _run() -> void:
	await SceneRouter.fade_in_async(2.2)
	await say_wait("A town. Real walls, real smoke, real people.", 3.6)

	var beggar_zone := make_trigger(Vector3(10, 4, 4), Vector3(0, 1, -16))
	await beggar_zone.triggered

	player.frozen = true
	var beggar := NPC.new(1.6, Color(0.2, 0.17, 0.14))
	add_child(beggar)
	beggar.position = Vector3(1.6, 0.1, -20)
	beggar.rotation.y = deg_to_rad(160)
	await DialogueSystem.start([
		{"speaker": "Beggar", "text": "Alms? Bread? Anything... God stopped looking at this valley years ago."},
	])
	var choice: int = await DialogueSystem.ask("The beggar's hand stays open.", [
		"Give him what little you have.",
		"Ask why the tower matters so much.",
		"Say nothing and walk on.",
	])
	match choice:
		0:
			GameState.set_flag("gave_alms_babel")
			await DialogueSystem.start([
				{"speaker": "", "text": "You empty your pockets into his hand — not much, but everything."},
				{"speaker": "Beggar", "text": "...Thank you. You're the first face that's looked at mine all season."},
			])
		1:
			await DialogueSystem.start([
				{"speaker": "You", "text": "Why does everyone care so much about that tower?"},
				{"speaker": "Beggar", "text": "The king promised it would reach past the sky. Reach God, or replace Him — nobody's sure which anymore. Nobody down here got asked."},
			])
		_:
			GameState.set_flag("ignored_beggar_babel")
			await DialogueSystem.start([
				{"speaker": "", "text": "You walk past. His hand stays raised a moment longer than it should."},
			])
	await DialogueSystem.start([
		{"speaker": "", "text": "Nobody looks up here. Nobody looks at each other. Every eye is on the mountain."},
	])
	player.frozen = false

	var thief_zone := make_trigger(Vector3(10, 4, 4), Vector3(0, 1, -34))
	await thief_zone.triggered
	var thief := NPC.new(1.65, Color(0.12, 0.1, 0.12))
	add_child(thief)
	thief.position = Vector3(-6, 0.1, -36)
	thief.walk_to(thief.global_position + Vector3(12, 0, -3), 7.0)
	player.shake(0.8)
	AudioManager.play_sfx("whip", -16.0, 1.3)
	await say_wait("Something brushes your pocket. Your flint is gone.", 3.4)

	var sight_zone := make_trigger(Vector3(14, 6, 6), Vector3(0, 1, -58))
	await sight_zone.triggered
	AudioManager.play_sfx("rumble", -20.0)
	say("The tower eats the sky.", 3.4)
	await say_wait("And still they haul stones up its spine, hour after hour.", 4.0)

	var ramp_base_zone := make_trigger(Vector3(10, 4, 4), Vector3(0, 1, -72))
	await ramp_base_zone.triggered
	await _thief_return()

	# Altitude beats during the climb.
	_climb_watchers()

	# Summit trigger: an area on the platform.
	var summit_zone := make_trigger(Vector3(10, 4, 10),
			TOWER_POS + Vector3(0, 114.0, 0.0))
	await summit_zone.triggered
	await _summit_scene()


func _climb_watchers() -> void:
	var marks := [30.0, 60.0, 92.0]
	var lines := [
		"The ramp coils upward like a snake around a stick.",
		"Slaves pass you, coming down for more stones. Their eyes are closed. They still walk.",
		"The air thins. The chatter below sounds... wrong now.",
	]
	for i in marks.size():
		while is_instance_valid(player) and player.global_position.y < marks[i] and is_inside_tree():
			await get_tree().process_frame
		if not is_inside_tree():
			return
		say(lines[i], 4.2)


func _thief_return() -> void:
	player.frozen = true
	var thief := NPC.new(1.65, Color(0.12, 0.1, 0.12))
	add_child(thief)
	thief.position = Vector3(-3.5, 0.1, -74)
	thief.rotation.y = deg_to_rad(150)
	await DialogueSystem.start([
		{"speaker": "", "text": "A familiar shape, pressed against the stone, cornered by the ramp's edge."},
		{"speaker": "Thief", "text": "...You. I still have it. I was going to sell it, but— nobody's buying anything anymore."},
	])
	var thief_choice: int = await DialogueSystem.ask("He holds your flint out, half-offering, half-flinching.", [
		"Demand your flint back.",
		"Forgive him. Let him keep it.",
		"Ignore him and walk past.",
	])
	match thief_choice:
		0:
			GameState.set_flag("demanded_flint_babel")
			await DialogueSystem.start([
				{"speaker": "You", "text": "Give it back. It's mine."},
				{"speaker": "", "text": "He drops it into your hand without meeting your eyes."},
			])
		1:
			GameState.set_flag("forgave_thief_babel")
			await DialogueSystem.start([
				{"speaker": "You", "text": "Keep it. You need the light more than I do."},
				{"speaker": "Thief", "text": "...Why?"},
				{"speaker": "", "text": "You don't have an answer. You walk on anyway."},
			])
		_:
			GameState.set_flag("ignored_thief_babel")
			await DialogueSystem.start([
				{"speaker": "", "text": "You walk past without a word. He watches you go, still holding it out."},
			])
	player.frozen = false


func _summit_scene() -> void:
	player.frozen = true
	var king := NPC.new(1.8, Color(0.55, 0.42, 0.12))
	add_child(king)
	king.position = TOWER_POS + Vector3(0, 113.0, 2.0)
	king.rotation.y = deg_to_rad(180)
	ForestBuilder.solid_box(self, TOWER_POS + Vector3(0, 113.6, 4.5), Vector3(2.0, 1.2, 1.2), ProcMat.gold())

	AudioManager.play_sfx("rumble", -16.0)
	await DialogueSystem.start([
		{"speaker": "King of Babel", "text": "EN — Ten thousand hands, one dream! We will storm the gates of Heaven and take our place by force!"},
		{"speaker": "King of Babel", "text": "LA — Ascendemus in caelum et erimus similes Altissimo!"},
		{"speaker": "King of Babel", "text": "GR — Tha anevoume ston ourano tha to agorasoume me liga lefta!"},
		{"speaker": "King of Babel", "text": "RU — My voshyom na nebo, i nikto nam ne ukazchik!"},
		{"speaker": "King of Babel", "text": "AR — Hal nastatee' an nas'ada ila as-sama'? Jami'an, sa-namtalik hadhihi al-ard!"},
		{"speaker": "", "text": "Every language you have ever heard. One sentence underneath them all: we do not need Him."},
	])

	var king_choice: int = await DialogueSystem.ask("The crowd below roars. What do you do?", [
		"Raise your voice and cheer with them.",
		"Stay silent and watch.",
		"Bow your head and pray.",
	])
	match king_choice:
		0:
			GameState.set_flag("cheered_babel_king")
			await DialogueSystem.start([
				{"speaker": "", "text": "You add your voice to the roar. For a moment it feels like belonging."},
			])
		1:
			GameState.set_flag("silent_at_babel_king")
			await DialogueSystem.start([
				{"speaker": "", "text": "You say nothing. The silence feels like the only honest thing left in you."},
			])
		_:
			GameState.set_flag("prayed_at_babel_king")
			await DialogueSystem.start([
				{"speaker": "", "text": "You bow your head, and pray for whoever survives what comes next."},
			])

	# Punishment.
	_babbling = true
	_babble_loop()
	AudioManager.play_sfx("crash", -4.0, 0.6)
	AudioManager.play_sfx("rumble", -6.0)
	player.shake(2.0)
	env.environment.background_color = Color(0.35, 0.35, 0.45)
	var tw := create_tween()
	tw.tween_property(env.environment, "background_color", Color(0.012, 0.015, 0.03), 2.5)
	var fall := create_tween()
	fall.tween_property(king, "rotation:z", deg_to_rad(88.0), 1.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	for slave in _slaves:
		if is_instance_valid(slave):
			slave.halt()
	await wait(3.5)
	_babbling = false
	await DialogueSystem.start([
		{"speaker": "", "text": "The words scatter like startled birds. No two mouths agree anymore."},
		{"speaker": "", "text": "The wind tears at the tower's crown like a leaf. It holds. You do not — you step into the air."},
	])

	# Glide down.
	player.gliding = true
	player.velocity = Vector3(0, 7.0, 0)
	player.frozen = false
	AudioManager.play_music("wind", -4.0)
	while is_instance_valid(player) and player.gliding:
		await get_tree().process_frame
	checkpoint("ending")
	await say_wait("Soft earth. Wet grass. The tower is a scar on the horizon.", 4.2)
	GameState.go_to_chapter("ending")


func _babble_loop() -> void:
	var fragments := [
		"Was ist geschehen?", "Gde ya?", "Non capisco!", "Pou eimai?",
		"Where is everyone—", "Que pasa?!", "Co sie dzieje?", "Hvaer er timinn?",
	]
	var i := 0
	while _babbling and is_inside_tree():
		Subtitles.show_line(fragments[i % fragments.size()], 0.9)
		i += 1
		await wait(0.45)
