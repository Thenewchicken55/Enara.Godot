extends CanvasLayer
## Pause overlay: resume, save, settings (volumes, sensitivity, fullscreen),
## and quitting to the menu or desktop.
##
## Autoloaded as `PauseMenu`. Toggled with the "pause" action (Esc).

var _root: Control
var _settings_panel: PanelContainer
var _saved_note: Label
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

	vbox.add_child(_make_button("Resume", resume))
	vbox.add_child(_make_button("Save Journey", _on_save))

	var settings_btn := _make_button("Settings", _toggle_settings)
	vbox.add_child(settings_btn)

	_settings_panel = PanelContainer.new()
	var sbox := VBoxContainer.new()
	sbox.add_theme_constant_override("separation", 4)
	_settings_panel.add_child(sbox)
	sbox.add_child(_make_slider_row("Master Volume", GameState.settings["volume_master"],
			func(v: float) -> void:
				GameState.settings["volume_master"] = v
				AudioManager.set_volume("Master", v)))
	sbox.add_child(_make_slider_row("Music Volume", GameState.settings["volume_music"],
			func(v: float) -> void:
				GameState.settings["volume_music"] = v
				AudioManager.set_volume("Music", v)))
	sbox.add_child(_make_slider_row("SFX Volume", GameState.settings["volume_sfx"],
			func(v: float) -> void:
				GameState.settings["volume_sfx"] = v
				AudioManager.set_volume("SFX", v)))
	sbox.add_child(_make_slider_row("Mouse Sensitivity", GameState.settings["mouse_sensitivity"],
			func(v: float) -> void: GameState.settings["mouse_sensitivity"] = v))
	var fs_btn := Button.new()
	fs_btn.text = "Toggle Fullscreen"
	fs_btn.pressed.connect(_toggle_fullscreen)
	sbox.add_child(fs_btn)
	_settings_panel.visible = false
	vbox.add_child(_settings_panel)

	vbox.add_child(_make_button("Quit to Menu", _quit_to_menu))
	vbox.add_child(_make_button("Quit Game", _quit_game))

	_saved_note = Label.new()
	_saved_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_saved_note.add_theme_font_size_override("font_size", 15)
	_saved_note.add_theme_color_override("font_color", Color(0.6, 0.85, 0.6))
	vbox.add_child(_saved_note)


func _make_button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 38)
	b.pressed.connect(action)
	return b


func _make_slider_row(label_text: String, initial: float, on_change: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(170, 0)
	lbl.add_theme_font_size_override("font_size", 15)
	row.add_child(lbl)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = initial
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(on_change)
	row.add_child(slider)
	return row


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


func _toggle_settings() -> void:
	_settings_panel.visible = not _settings_panel.visible


func _toggle_fullscreen() -> void:
	var win := get_window()
	if win.mode == Window.MODE_FULLSCREEN:
		win.mode = Window.MODE_WINDOWED
	else:
		win.mode = Window.MODE_FULLSCREEN


func _quit_to_menu() -> void:
	get_tree().paused = false
	_root.visible = false
	AudioManager.stop_music(0.5)
	GameState.current_chapter = "boot"
	SceneRouter.goto_scene("res://scenes/boot/boot.tscn")


func _quit_game() -> void:
	SaveSystem.save_game()
	get_tree().quit()
