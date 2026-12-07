extends Node
## Persists run progress and settings to `user://enara_save.json`.
##
## Autoloaded as `SaveSystem`. All writes are small JSON documents; corrupt or
## missing files are treated as "no save" rather than an error.

const SAVE_PATH := "user://enara_save.json"
const SAVE_TMP_PATH := SAVE_PATH + ".tmp"

## Bump whenever the save schema changes, and add a migration case in
## `_migrate()` below for the version being left behind.
const CURRENT_SAVE_VERSION := 1


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


## Writes the save atomically: the full document is written and verified in a
## temp file first, and only then swapped into place, so a crash or full disk
## mid-write can never leave a truncated/corrupt save behind.
func save_game() -> void:
	GameState.settings["last_saved_unix"] = Time.get_unix_time_from_system()
	var data := {
		"version": CURRENT_SAVE_VERSION,
		"chapter": GameState.current_chapter,
		"flags": GameState.story_flags,
		"prayers_said": GameState.prayers_said,
		"times_forsaken": GameState.times_forsaken,
		"settings": GameState.settings,
	}
	var json_text := JSON.stringify(data, "\t")

	var f := FileAccess.open(SAVE_TMP_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("SaveSystem: could not open %s for writing." % SAVE_TMP_PATH)
		return
	f.store_string(json_text)
	f.close()

	# Verify the temp file actually landed on disk and parses back as the
	# JSON we just wrote before it's allowed to become the real save.
	var verify := FileAccess.open(SAVE_TMP_PATH, FileAccess.READ)
	if verify == null:
		push_warning("SaveSystem: could not reopen %s to verify write." % SAVE_TMP_PATH)
		return
	var verify_text := verify.get_as_text()
	verify.close()
	if verify_text.is_empty() or not (JSON.parse_string(verify_text) is Dictionary):
		push_warning("SaveSystem: temp save at %s failed verification; keeping previous save." % SAVE_TMP_PATH)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_TMP_PATH))
		return

	# Swap the verified temp file into place. DirAccess.rename_absolute() is
	# not guaranteed to overwrite an existing target on every platform, so the
	# previous save is removed first; the temp file has already been verified,
	# so the window between the two is the smallest risk we can get without
	# OS-level atomic replace support.
	var real_path := ProjectSettings.globalize_path(SAVE_PATH)
	var tmp_path := ProjectSettings.globalize_path(SAVE_TMP_PATH)
	if FileAccess.file_exists(SAVE_PATH):
		var remove_err := DirAccess.remove_absolute(real_path)
		if remove_err != OK:
			push_warning("SaveSystem: could not remove old save at %s (error %d); leaving temp save in place." % [SAVE_PATH, remove_err])
			return
	var rename_err := DirAccess.rename_absolute(tmp_path, real_path)
	if rename_err != OK:
		push_warning("SaveSystem: could not move temp save into place (error %d)." % rename_err)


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


## Migrates a loaded save dict forward to CURRENT_SAVE_VERSION in place.
##
## To add a migration when the schema changes: bump CURRENT_SAVE_VERSION,
## then add an `if from_version < N:` block here that transforms `data` from
## the previous shape into the new one (e.g. renaming/defaulting a key).
## Keep each block self-contained so migrations can chain across versions.
func _migrate(data: Dictionary) -> Dictionary:
	var from_version := int(data.get("version", 0))
	if from_version < 1:
		# Pre-versioning saves: nothing to transform, just adopt the schema.
		pass
	# (No migrations needed yet for version 1 -> CURRENT_SAVE_VERSION.)
	data["version"] = CURRENT_SAVE_VERSION
	return data


## Applies a loaded save into GameState and returns true on success.
func apply_to_game_state() -> bool:
	var data := load_game()
	if data.is_empty() or not data.has("chapter"):
		return false
	data = _migrate(data)
	var chapter_id := str(data["chapter"])
	if not GameState.CHAPTERS.has(chapter_id):
		push_warning("SaveSystem: save file has unknown chapter id %s; treating as no save." % chapter_id)
		return false
	GameState.current_chapter = chapter_id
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
