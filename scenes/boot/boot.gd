extends Control
## Main menu. Title, New Journey, Continue (when a save exists), Settings,
## Credits, Content Notes, and Quit — over a quiet wind ambience with the
## occasional far bell.

const LABEL_WIDTH := 180.0

var _continue_btn: Button
var _settings_panel: PanelContainer


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ScreenEffects.reset()
	_apply_all_settings()
	AudioManager.play_music("wind", -16.0)
	_bell_timer()
	_build_ui()


## Applies every persisted setting to the running engine: audio buses,
## fullscreen, graphics quality, color mode, subtitle look, and any rebound
## keys. Called on boot and again after loading a save, so a saved preference
## always takes effect immediately.
func _apply_all_settings() -> void:
	AudioManager.set_volume("Master", GameState.settings["volume_master"])
	AudioManager.set_volume("Music", GameState.settings["volume_music"])
	AudioManager.set_volume("SFX", GameState.settings["volume_sfx"])
	Graphics.apply(GameState.settings.get("graphics_quality", "high"))
	ScreenEffects.set_color_mode(GameState.settings.get("color_mode", "off"))
	Subtitles.apply_settings()
	GameState.reapply_input_map()
	var win := get_window()
	win.mode = Window.MODE_FULLSCREEN if GameState.settings["fullscreen"] else Window.MODE_WINDOWED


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
	vbox.add_child(_menu_button("Credits", _on_credits))
	vbox.add_child(_menu_button("Content Notes", _on_content_notes))
	vbox.add_child(_menu_button("Quit", func() -> void: get_tree().quit()))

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
	sbox.add_child(SettingsPanelBuilder.make_button("Toggle Fullscreen", func() -> void:
		var win := get_window()
		var now_fullscreen := win.mode != Window.MODE_FULLSCREEN
		win.mode = Window.MODE_FULLSCREEN if now_fullscreen else Window.MODE_WINDOWED
		GameState.settings["fullscreen"] = now_fullscreen))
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


## Applies a new FOV live to whichever player instance currently exists, if
## any (there usually isn't one from the main menu, but this keeps the same
## slider callback shape usable from the pause menu's identical row).
func _on_fov_changed(v: float) -> void:
	GameState.settings["fov"] = v
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		player.set_fov(v)


func _on_credits() -> void:
	SceneRouter.goto_scene("res://scenes/credits/credits.tscn")


## Reopens the content-warning text as a plain read-only dialog. Does not
## touch "seen_content_warning" — this is just for re-reading it, not gating.
func _on_content_notes() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "Content Notes"
	dialog.dialog_text = ContentWarning.WARNING_TEXT
	dialog.ok_button_text = "Close"
	add_child(dialog)
	dialog.popup_centered(Vector2(560, 380))
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)


func _on_new_journey() -> void:
	GameState.reset_story()
	SaveSystem.delete_save()
	AudioManager.play_sfx("bell", -10.0)
	GameState.go_to_chapter("drive")


func _on_continue() -> void:
	if SaveSystem.apply_to_game_state():
		_apply_all_settings()
		AudioManager.play_sfx("bell", -12.0)
		SceneRouter.goto_scene(GameState.CHAPTERS[GameState.current_chapter])
	else:
		_continue_btn.disabled = true


func _toggle_settings() -> void:
	_settings_panel.visible = not _settings_panel.visible
