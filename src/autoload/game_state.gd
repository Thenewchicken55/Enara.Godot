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
}


func _enter_tree() -> void:
	_setup_input_map()


## Sets (or clears) a story flag and notifies listeners.
func set_flag(flag: StringName, value: bool = true) -> void:
	story_flags[flag] = value
	flag_changed.emit(flag, value)


func get_flag(flag: StringName) -> bool:
	return story_flags.get(flag, false)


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


func _setup_input_map() -> void:
	var bindings := {
		"move_forward": [KEY_W, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"interact": [KEY_E],
		"sprint": [KEY_SHIFT],
		"skip_cutscene": [KEY_SPACE],
		"pause": [KEY_ESCAPE],
	}
	for action in bindings.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in bindings[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
