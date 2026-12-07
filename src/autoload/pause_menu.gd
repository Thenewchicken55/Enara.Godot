extends CanvasLayer
## Pause overlay: resume, save, settings (volumes, sensitivity, fullscreen,
## accessibility, key rebinding), a last-saved indicator, and quitting to the
## menu or desktop.
##
## Autoloaded as `PauseMenu`. Toggled with the "pause" action (Esc).

const LABEL_WIDTH := 170.0

var _root: Control
var _settings_panel: PanelContainer
var _saved_note: Label
var _last_saved_label: Label
var _was_paused_by_me := false


func _ready() -> void:
	layer = 99
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_root.visible = false


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.65)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.04, 0.07, 0.96)
	sb.border_color = Color(0.72, 0.58, 0.25, 0.8)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 40.0
	sb.content_margin_right = 40.0
	sb.content_margin_top = 28.0
	sb.content_margin_bottom = 28.0
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(340, 0)
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(0.9, 0.74, 0.36))
	vbox.add_child(title)

	vbox.add_child(SettingsPanelBuilder.make_button("Resume", resume))
	vbox.add_child(SettingsPanelBuilder.make_button("Save Journey", _on_save))

	var settings_btn := SettingsPanelBuilder.make_button("Settings", _toggle_settings)
	vbox.add_child(settings_btn)

	_settings_panel = PanelContainer.new()
	var sbox := VBoxContainer.new()
	sbox.add_theme_constant_override("separation", 4)
	_settings_panel.add_child(sbox)
	sbox.add_child(SettingsPanelBuilder.make_slider_row("Master Volume", GameState.settings["volume_master"],
			func(v: float) -> void:
				GameState.settings["volume_master"] = v
				AudioManager.set_volume("Master", v), 0.0, 1.0, 0.05, LABEL_WIDTH))
	sbox.add_child(SettingsPanelBuilder.make_slider_row("Music Volume", GameState.settings["volume_music"],
			func(v: float) -> void:
				GameState.settings["volume_music"] = v
				AudioManager.set_volume("Music", v), 0.0, 1.0, 0.05, LABEL_WIDTH))
	sbox.add_child(SettingsPanelBuilder.make_slider_row("SFX Volume", GameState.settings["volume_sfx"],
			func(v: float) -> void:
				GameState.settings["volume_sfx"] = v
				AudioManager.set_volume("SFX", v), 0.0, 1.0, 0.05, LABEL_WIDTH))
	sbox.add_child(SettingsPanelBuilder.make_slider_row("Mouse Sensitivity", GameState.settings["mouse_sensitivity"],
			func(v: float) -> void: GameState.settings["mouse_sensitivity"] = v, 0.0, 1.0, 0.05, LABEL_WIDTH))
	sbox.add_child(SettingsPanelBuilder.make_button("Toggle Fullscreen", _toggle_fullscreen))
	sbox.add_child(SettingsPanelBuilder.make_graphics_quality_row(LABEL_WIDTH))
	sbox.add_child(SettingsPanelBuilder.make_color_mode_row(LABEL_WIDTH))
	sbox.add_child(SettingsPanelBuilder.make_slider_row("Field of View", GameState.settings.get("fov", 78.0),
			_on_fov_changed, 65.0, 100.0, 1.0, LABEL_WIDTH))
	sbox.add_child(SettingsPanelBuilder.make_slider_row("Subtitle Size", GameState.settings.get("subtitle_size", 1.0),
			func(v: float) -> void:
				GameState.settings["subtitle_size"] = v
				Subtitles.apply_settings(), 0.75, 1.6, 0.05, LABEL_WIDTH))
	sbox.add_child(SettingsPanelBuilder.make_slider_row("Subtitle Background", GameState.settings.get("subtitle_bg_opacity", 0.0),
			func(v: float) -> void:
				GameState.settings["subtitle_bg_opacity"] = v
				Subtitles.apply_settings(), 0.0, 1.0, 0.05, LABEL_WIDTH))
	sbox.add_child(SettingsPanelBuilder.make_toggle_row("Reduce Motion/Flash", GameState.settings.get("reduce_motion", false),
			func(v: bool) -> void: GameState.settings["reduce_motion"] = v, LABEL_WIDTH))
	sbox.add_child(SettingsPanelBuilder.make_slider_row("QTE Time Multiplier", GameState.settings.get("qte_time_multiplier", 1.0),
			func(v: float) -> void: GameState.settings["qte_time_multiplier"] = v, 1.0, 2.5, 0.1, LABEL_WIDTH))
	sbox.add_child(SettingsPanelBuilder.make_toggle_row("QTE Assist (Any Key)", GameState.settings.get("qte_assist_mode", false),
			func(v: bool) -> void: GameState.settings["qte_assist_mode"] = v, LABEL_WIDTH))
	sbox.add_child(SettingsPanelBuilder.make_rebind_section(LABEL_WIDTH))
	_settings_panel.visible = false
	vbox.add_child(_settings_panel)

	vbox.add_child(SettingsPanelBuilder.make_button("Quit to Menu", _quit_to_menu))
	vbox.add_child(SettingsPanelBuilder.make_button("Quit Game", _quit_game))

	_saved_note = Label.new()
	_saved_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_saved_note.add_theme_font_size_override("font_size", 15)
	_saved_note.add_theme_color_override("font_color", Color(0.6, 0.85, 0.6))
	vbox.add_child(_saved_note)

	_last_saved_label = Label.new()
	_last_saved_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_last_saved_label.add_theme_font_size_override("font_size", 13)
	_last_saved_label.add_theme_color_override("font_color", Color(0.55, 0.55, 0.6))
	vbox.add_child(_last_saved_label)


## Applies a new FOV live to whichever player instance currently exists.
func _on_fov_changed(v: float) -> void:
	GameState.settings["fov"] = v
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		player.set_fov(v)


## Refreshes the "Last saved: ..." label from GameState.settings["last_saved_unix"].
func _update_last_saved_label() -> void:
	var t: float = GameState.settings.get("last_saved_unix", 0.0)
	_last_saved_label.text = "Last saved: %s" % _format_relative_time(t)


## A short, simple relative-time string ("just now" / "3 min ago" / ...).
func _format_relative_time(unix_then: float) -> String:
	if unix_then <= 0.0:
		return "never"
	var delta := int(maxf(0.0, Time.get_unix_time_from_system() - unix_then))
	if delta < 60:
		return "just now"
	if delta < 3600:
		var mins := delta / 60
		return "%d min ago" % mins
	if delta < 86400:
		var hrs := delta / 3600
		return "%d hour%s ago" % [hrs, "" if hrs == 1 else "s"]
	var days := delta / 86400
	return "%d day%s ago" % [days, "" if days == 1 else "s"]


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if get_tree().paused:
			resume()
		else:
			open()


func open() -> void:
	get_tree().paused = true
	_was_paused_by_me = true
	_saved_note.text = ""
	_update_last_saved_label()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_root.visible = true


func resume() -> void:
	get_tree().paused = false
	_was_paused_by_me = false
	_root.visible = false
	if get_tree().get_first_node_in_group("player") != null:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_save() -> void:
	SaveSystem.save_game()
	_saved_note.text = "Journey saved."
	_update_last_saved_label()


func _toggle_settings() -> void:
	_settings_panel.visible = not _settings_panel.visible


func _toggle_fullscreen() -> void:
	var win := get_window()
	var now_fullscreen := win.mode != Window.MODE_FULLSCREEN
	win.mode = Window.MODE_FULLSCREEN if now_fullscreen else Window.MODE_WINDOWED
	GameState.settings["fullscreen"] = now_fullscreen


func _quit_to_menu() -> void:
	get_tree().paused = false
	_root.visible = false
	AudioManager.stop_music(0.5)
	ScreenEffects.reset()
	GameState.current_chapter = "boot"
	SceneRouter.goto_scene("res://scenes/boot/boot.tscn")


func _quit_game() -> void:
	SaveSystem.save_game()
	get_tree().quit()
