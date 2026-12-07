extends ChapterBase
## The Fork: a moonlit clearing where the trail splits into the three
## tribulations. Interact with a lantern to choose a path.

const PATHS := [
	{
		"id": "path1",
		"sign": "A LIGHT IN THE TREES",
		"angle_deg": -42.0,
		"light_color": Color(1.0, 0.95, 0.8),
		"hint_sfx": "creak",
		"hint_line": "Something creaks, off among the trees.",
	},
	{
		"id": "path3",
		"sign": "BELLS BEYOND THE RIDGE",
		"angle_deg": 0.0,
		"light_color": Color(1.0, 0.75, 0.4),
		"hint_sfx": "bell",
		"hint_line": "A bell, faint, carried on the wind.",
	},
	{
		"id": "path2",
		"sign": "SMOKE OVER THE VALLEY",
		"angle_deg": 42.0,
		"light_color": Color(0.6, 0.75, 1.0),
		"hint_sfx": "rumble",
		"hint_line": "A low rumble rolls up from the valley.",
	},
]

var env: WorldEnvironment

## Lantern-mouth world position per path id, used by _process to detect the
## player approaching a path before they commit to it.
var _mouths: Dictionary = {}
## Path ids that have already played their preview hint this visit.
var _hinted: Dictionary = {}

const PREVIEW_RADIUS := 5.0


func _ready() -> void:
	AudioManager.play_music("wind", -12.0)
	_build_world()
	_run()


func _build_world() -> void:
	env = ForestBuilder.night_environment(self, 0.03, 0.26)
	ForestBuilder.moonlight(self, 0.35)
	ForestBuilder.ground(self)
	ForestBuilder.trail(self, 60.0)
	ForestBuilder.trail_curbs(self, 60.0)
	ForestBuilder.trail_markers(self, 60.0, 2.6, 16.0, 502)
	ForestBuilder.scatter_trees(self, 80.0, 9.0, 2.4, 4242)

	player = spawn_player(Vector3(0, 0.15, 6), 0.0, 0.0)

	# Central cairn.
	for i in 5:
		var s := 1.3 - i * 0.22
		ForestBuilder.solid_box(self, Vector3(0, 0.25 + i * 0.45, -2), Vector3(s, 0.45, s),
				ProcMat.dark_stone(), float(i) * 17.0)

	for p in PATHS:
		var dir := Vector3(sin(deg_to_rad(p["angle_deg"])), 0, -cos(deg_to_rad(p["angle_deg"])))
		var mouth: Vector3 = dir * 7.0 + Vector3(0, 0, -2)
		ForestBuilder.sign_post(self, mouth + dir * -1.2, p["angle_deg"], p["sign"])
		var lantern := OmniLight3D.new()
		lantern.light_color = p["light_color"]
		lantern.light_energy = 2.2
		lantern.omni_range = 9.0
		lantern.position = mouth + Vector3(0, 1.6, 0)
		add_child(lantern)
		ForestBuilder.box(self, mouth + Vector3(0, 0.8, 0), Vector3(0.22, 1.6, 0.22), ProcMat.wood())
		var trail_strip := ForestBuilder.box(self,
				mouth + dir * 14.0 + Vector3(0, 0.012, 0), Vector3(2.2, 0.05, 30.0), ProcMat.dirt_trail(),
				p["angle_deg"])
		trail_strip.visibility_range_end = 90.0

		var it := make_interactable("Take this path", mouth, Vector3(3, 2.5, 3),
				func(_p: Node) -> void: _choose_path(p))
		it.set_meta("path_id", p["id"])

		_mouths[p["id"]] = mouth


## Plays a one-shot audio/subtitle hint the first time the player wanders
## near a path's mouth, ahead of actually committing via the interactable.
## Deliberately subtle — a preview, not an explanation of what lies ahead.
func _process(_delta: float) -> void:
	if not is_instance_valid(player):
		return
	for path_id in _mouths.keys():
		if _hinted.has(path_id):
			continue
		var mouth: Vector3 = _mouths[path_id]
		if player.global_position.distance_to(mouth) <= PREVIEW_RADIUS:
			_hinted[path_id] = true
			_preview_path(path_id)


func _preview_path(path_id: String) -> void:
	for p in PATHS:
		if p["id"] == path_id:
			AudioManager.play_sfx(p["hint_sfx"], -14.0, 1.0)
			say(p["hint_line"], 3.0)
			return


func _run() -> void:
	await SceneRouter.fade_in_async(2.0)
	await wait(1.0)
	say("The trail splits three ways under a sky that has stopped helping.", 4.5)


func _choose_path(p: Dictionary) -> void:
	if player != null:
		player.frozen = true
	var choice: int = await DialogueSystem.ask(
			"The %s.\n\nTake this path?" % str(p["sign"]).to_lower().replace("_", " "),
			["Yes — walk on.", "Not yet."])
	if choice == 0:
		checkpoint(str(p["id"]))
		GameState.set_flag("path_" + str(p["id"]))
		GameState.go_to_chapter(str(p["id"]))
	elif player != null:
		player.frozen = false
