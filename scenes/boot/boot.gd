extends Control
## Main menu. Title, New Journey, Continue (when a save exists), Settings,
## and Quit — over a quiet wind ambience with the occasional far bell.

var _continue_btn: Button
var _settings_panel: PanelContainer


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioManager.set_volume("Master", GameState.settings["volume_master"])
	AudioManager.set_volume("Music", GameState.settings["volume_music"])
	AudioManager.set_volume("SFX", GameState.settings["volume_sfx"])
	AudioManager.play_music("wind", -16.0)
	_bell_timer()
	_build_ui()


func _bell_timer() -> void:
	while is_inside_tree():
		await get_tree().create_timer(randf_range(14.0, 26.0)).timeout
		if not is_inside_tree():
			return
		AudioManager.play_sfx("bell", -18.0, randf_range(0.5, 0.7))


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.035, 0.06)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var glow := ColorRect.new()
	glow.color = Color(0.55, 0.42, 0.15, 0.05)
	glow.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	glow.custom_minimum_size = Vector2(600, 600)
	glow.offset_left = -300.0
	glow.offset_right = 300.0
	glow.offset_top = -260.0
	glow.offset_bottom = 340.0
	add_child(glow)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	vbox.anchor_left = 0.5
	vbox.anchor_right = 0.5
	vbox.anchor_top = 0.5
	vbox.anchor_bottom = 0.5
	vbox.offset_left = -220.0
	vbox.offset_right = 220.0
	vbox.offset_top = -280.0
	vbox.offset_bottom = 320.0
	add_child(vbox)

	var title := Label.new()
	title.text = "ENARA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 84)
	title.add_theme_color_override("font_color", Color(0.9, 0.74, 0.36))
	vbox.add_child(title)

	var rule := ColorRect.new()
	rule.color = Color(0.9, 0.74, 0.36, 0.6)
	rule.custom_minimum_size = Vector2(0, 2)
	vbox.add_child(rule)

	var subtitle := Label.new()
	subtitle.text = "\"Light\" — a journey of falling and returning"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_font_size_override("font_size", 20)
	subtitle.add_theme_color_override("font_color", Color(0.72, 0.7, 0.66))
	vbox.add_child(subtitle)

	vbox.add_child(_spacer(22))

	vbox.add_child(_menu_button("New Journey", _on_new_journey))
	_continue_btn = _menu_button("Continue", _on_continue)
	_continue_btn.disabled = not SaveSystem.has_save()
	if not SaveSystem.has_save():
		_continue_btn.tooltip_text = "No saved journey yet."
	vbox.add_child(_continue_btn)
	vbox.add_child(_menu_button("Settings", _toggle_settings))
	vbox.add_child(_menu_button("Quit", func() -> void: get_tree().quit()))

	_settings_panel = PanelContainer.new()
	var sbox := VBoxContainer.new()
	sbox.add_theme_constant_override("separation", 4)
	_settings_panel.add_child(sbox)
	sbox.add_child(_slider_row("Master Volume", GameState.settings["volume_master"],
			func(v: float) -> void:
				GameState.settings["volume_master"] = v
				AudioManager.set_volume("Master", v)))
	sbox.add_child(_slider_row("Music Volume", GameState.settings["volume_music"],
			func(v: float) -> void:
				GameState.settings["volume_music"] = v
				AudioManager.set_volume("Music", v)))
	sbox.add_child(_slider_row("SFX Volume", GameState.settings["volume_sfx"],
			func(v: float) -> void:
				GameState.settings["volume_sfx"] = v
				AudioManager.set_volume("SFX", v)))
	sbox.add_child(_slider_row("Mouse Sensitivity", GameState.settings["mouse_sensitivity"],
			func(v: float) -> void: GameState.settings["mouse_sensitivity"] = v))
	var fs_btn := Button.new()
	fs_btn.text = "Toggle Fullscreen"
	fs_btn.pressed.connect(func() -> void:
		var win := get_window()
		win.mode = Window.MODE_WINDOWED if win.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN)
	sbox.add_child(fs_btn)
	_settings_panel.visible = false
	vbox.add_child(_settings_panel)

	var footer := Label.new()
	footer.text = "Made with Godot 4  ·  Esc pauses in-game  ·  Hold SPACE to fast-forward cutscenes"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 14)
	footer.add_theme_color_override("font_color", Color(0.45, 0.45, 0.48))
	footer.anchor_top = 1.0
	footer.anchor_bottom = 1.0
	footer.anchor_left = 0.0
	footer.anchor_right = 1.0
	footer.offset_top = -40.0
	footer.offset_bottom = -16.0
	add_child(footer)


func _spacer(height: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, height)
	return c


func _menu_button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 46)
	b.pressed.connect(action)
	return b


func _slider_row(label_text: String, initial: float, on_change: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(180, 0)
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


func _on_new_journey() -> void:
	GameState.reset_story()
	SaveSystem.delete_save()
	AudioManager.play_sfx("bell", -10.0)
	GameState.go_to_chapter("drive")


func _on_continue() -> void:
	if SaveSystem.apply_to_game_state():
		AudioManager.play_sfx("bell", -12.0)
		SceneRouter.goto_scene(GameState.CHAPTERS[GameState.current_chapter])
	else:
		_continue_btn.disabled = true


func _toggle_settings() -> void:
	_settings_panel.visible = not _settings_panel.visible
