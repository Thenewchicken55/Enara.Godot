extends Control
## Credits screen: an auto-scrolling roll over a quiet drone, with a skip.

const ROLL_SPEED := 34.0

var _roll: VBoxContainer


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioManager.play_music("drone", -20.0)
	_build_ui()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.022, 0.04)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var clip := Control.new()
	clip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip.clip_contents = true
	add_child(clip)

	_roll = VBoxContainer.new()
	_roll.add_theme_constant_override("separation", 26)
	_roll.anchor_left = 0.5
	_roll.anchor_right = 0.5
	_roll.offset_left = -280.0
	_roll.offset_right = 280.0
	_roll.offset_top = get_viewport_rect().size.y
	clip.add_child(_roll)

	_add_heading("ENARA")
	_add_line("\"Light\" — a journey of falling and returning")
	_add_spacer(50.0)

	_add_role("Written & Directed by", "The Developer")
	_add_role("Programming", "The Developer")
	_add_role("Procedural World & Materials", "The Developer")
	_add_role("Procedural Music & Sound", "The Developer")
	_add_role("Narrative Design", "The Developer")
	_add_spacer(40.0)

	_add_role("Engine", "Godot Engine 4.7")
	_add_role("Built With", "Claude Code")
	_add_spacer(40.0)

	_add_role("Scripture Quoted", "Psalm 50 (LXX), The Jesus Prayer")
	_add_role("Special Thanks", "Everyone who kept walking")
	_add_spacer(70.0)

	_add_heading("ENARA MEANS LIGHT")
	_add_line("Thank you for playing.")
	_add_spacer(140.0)

	var back := Button.new()
	back.text = "Back  [ESC]"
	back.custom_minimum_size = Vector2(220, 46)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(_on_back)
	add_child(back)
	back.anchor_left = 0.5
	back.anchor_right = 0.5
	back.anchor_top = 1.0
	back.anchor_bottom = 1.0
	back.offset_left = -110.0
	back.offset_right = 110.0
	back.offset_top = -76.0
	back.offset_bottom = -30.0

	var hint := Label.new()
	hint.text = "Hold SPACE to skip"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.5, 0.5, 0.54))
	hint.anchor_left = 0.5
	hint.anchor_right = 0.5
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = -160.0
	hint.offset_right = 160.0
	hint.offset_top = -22.0
	hint.offset_bottom = -4.0
	add_child(hint)


func _add_heading(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 46)
	l.add_theme_color_override("font_color", Color(0.9, 0.74, 0.36))
	_roll.add_child(l)


func _add_line(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", Color(0.75, 0.73, 0.68))
	_roll.add_child(l)


func _add_role(role: String, name_text: String) -> void:
	var role_l := Label.new()
	role_l.text = role.to_upper()
	role_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	role_l.add_theme_font_size_override("font_size", 14)
	role_l.add_theme_color_override("font_color", Color(0.55, 0.55, 0.6))
	_roll.add_child(role_l)

	var name_l := Label.new()
	name_l.text = name_text
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.add_theme_font_size_override("font_size", 24)
	name_l.add_theme_color_override("font_color", Color(0.92, 0.9, 0.86))
	_roll.add_child(name_l)


func _add_spacer(height: float) -> void:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, height)
	_roll.add_child(c)


func _process(delta: float) -> void:
	var speed := ROLL_SPEED
	if Input.is_action_pressed("skip_cutscene"):
		speed *= 6.0
	_roll.position.y -= speed * delta
	if _roll.position.y < -_roll.size.y - 40.0:
		_on_back()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("interact"):
		_on_back()


func _on_back() -> void:
	AudioManager.stop_music(0.6)
	SceneRouter.goto_scene("res://scenes/boot/boot.tscn")
