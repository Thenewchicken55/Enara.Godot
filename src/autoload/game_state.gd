extends Node
## Global story state, progression flags, settings, and chapter routing.
##
## Autoloaded as `GameState`. Registered first so the input map exists before
## any other system reads it.

signal flag_changed(flag: StringName, value: bool)

## Every playable chapter, by id. Save games store the id, never a raw path,
## so scenes can be moved without breaking saves.
const CHAPTERS := {
	"drive": "res://scenes/prologue/drive.tscn",
	"aftermath": "res://scenes/prologue/aftermath.tscn",
	"forest_limp": "res://scenes/chapter1/forest_limp.tscn",
	"the_fork": "res://scenes/fork/the_fork.tscn",
	"path1": "res://scenes/path1/path1_old_man.tscn",
	"path2": "res://scenes/path2/path2_babel.tscn",
	"path3": "res://scenes/path3/path3_monastery.tscn",
	"ending": "res://scenes/ending/ending.tscn",
	"lost": "res://scenes/path1/lost_ending.tscn",
}

## Default keyboard bindings, applied unless overridden by a per-action entry
## in `settings["keybinds"]` (a Dictionary of action name -> Array of
## physical_keycode ints, written by `rebind_action`).
const DEFAULT_BINDINGS := {
	"move_forward": [KEY_W, KEY_UP],
	"move_back": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"interact": [KEY_E],
	"sprint": [KEY_SHIFT],
	"skip_cutscene": [KEY_SPACE],
	"pause": [KEY_ESCAPE],
}

## Actions offered on the settings panels' key-rebind list, in display order.
const REBINDABLE_ACTIONS: Array[StringName] = [
	&"move_forward", &"move_back", &"move_left", &"move_right",
	&"interact", &"sprint", &"skip_cutscene", &"pause",
]

const ACTION_DISPLAY_NAMES := {
	"move_forward": "Move Forward",
	"move_back": "Move Back",
	"move_left": "Move Left",
	"move_right": "Move Right",
	"interact": "Interact",
	"sprint": "Sprint",
	"skip_cutscene": "Skip Cutscene",
	"pause": "Pause",
}

var story_flags := {}
var current_chapter := "boot"
var prayers_said := 0
var times_forsaken := 0
var settings := {
	"volume_master": 1.0,
	"volume_music": 1.0,
	"volume_sfx": 1.0,
	"mouse_sensitivity": 1.0,
	"fullscreen": false,
	"graphics_quality": "high",
	"qte_time_multiplier": 1.0,
	"qte_assist_mode": false,
	"reduce_motion": false,
	"fov": 78.0,
	"subtitle_size": 1.0,
	"subtitle_bg_opacity": 0.0,
	"color_mode": "off",
	"keybinds": {},
	"last_saved_unix": 0.0,
	"seen_content_warning": false,
}


func _enter_tree() -> void:
	_setup_input_map()


## Sets (or clears) a story flag and notifies listeners.
func set_flag(flag: StringName, value: bool = true) -> void:
	var key := String(flag)
	story_flags[key] = value
	flag_changed.emit(flag, value)


func get_flag(flag: StringName) -> bool:
	return story_flags.get(String(flag), false)


## Wipes all run-specific state. Used when starting a new journey.
func reset_story() -> void:
	story_flags.clear()
	prayers_said = 0
	times_forsaken = 0


## Records progress at a checkpoint and persists it immediately.
func checkpoint(chapter_id: String) -> void:
	current_chapter = chapter_id
	SaveSystem.save_game()


## Saves, then routes to another chapter through the fade transition.
func go_to_chapter(chapter_id: String) -> void:
	current_chapter = chapter_id
	SaveSystem.save_game()
	SceneRouter.goto_scene(CHAPTERS[chapter_id])


## (Re)builds the InputMap from `DEFAULT_BINDINGS`, with any per-action
## override in `settings["keybinds"]` replacing the default keys for that
## action. Safe to call again later (e.g. after a save is loaded) to apply
## keybinds that were not yet known at the very first, autoload-time call.
func _setup_input_map() -> void:
	var keybinds: Dictionary = settings.get("keybinds", {})
	for action in DEFAULT_BINDINGS.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		var override_keys: Variant = keybinds.get(action, [])
		var keys: Array = override_keys if override_keys is Array and not (override_keys as Array).is_empty() else DEFAULT_BINDINGS[action]
		for key in keys:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)


## Re-applies `settings["keybinds"]` to the live InputMap. Call after loading
## a save (whose settings may include rebinds) so they take effect without a
## restart, matching how other loaded settings are re-applied on continue.
func reapply_input_map() -> void:
	_setup_input_map()


## Rebinds `action` to a single physical key: updates the live InputMap
## immediately and persists the change so it survives a restart.
func rebind_action(action: StringName, physical_keycode: int) -> void:
	if not InputMap.has_action(action):
		return
	InputMap.action_erase_events(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = physical_keycode
	InputMap.action_add_event(action, ev)
	var keybinds: Dictionary = settings.get("keybinds", {})
	keybinds[String(action)] = [physical_keycode]
	settings["keybinds"] = keybinds
	SaveSystem.save_game()
