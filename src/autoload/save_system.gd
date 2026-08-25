extends Node
## Persists run progress and settings to `user://enara_save.json`.
##
## Autoloaded as `SaveSystem`. All writes are small JSON documents; corrupt or
## missing files are treated as "no save" rather than an error.

const SAVE_PATH := "user://enara_save.json"


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game() -> void:
	var data := {
		"version": 1,
		"chapter": GameState.current_chapter,
		"flags": GameState.story_flags,
		"prayers_said": GameState.prayers_said,
		"times_forsaken": GameState.times_forsaken,
		"settings": GameState.settings,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("SaveSystem: could not open %s for writing." % SAVE_PATH)
		return
	f.store_string(JSON.stringify(data, "\t"))


func load_game() -> Dictionary:
	if not has_save():
		return {}
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		return parsed
	return {}


## Applies a loaded save into GameState and returns true on success.
func apply_to_game_state() -> bool:
	var data := load_game()
	if data.is_empty() or not data.has("chapter"):
		return false
	GameState.current_chapter = str(data["chapter"])
	GameState.story_flags = data.get("flags", {})
	GameState.prayers_said = int(data.get("prayers_said", 0))
	GameState.times_forsaken = int(data.get("times_forsaken", 0))
	var saved_settings: Variant = data.get("settings", {})
	if saved_settings is Dictionary:
		for key in saved_settings.keys():
			GameState.settings[key] = saved_settings[key]
	return true


## Terminal endings delete the save so "Continue" starts clean next run.
func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
