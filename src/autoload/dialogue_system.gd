extends CanvasLayer
## Bottom dialogue box with typewriter text and branching choices.
##
## Autoloaded as `DialogueSystem`. Usage:
##   await DialogueSystem.start([{"speaker": "X", "text": "..."}, ...])
##   var choice := await DialogueSystem.ask("Well?", ["Yes", "No"])

signal dialogue_finished
signal choice_selected(index: int)

const CHAR_TIME := 0.026

var _root: Control
var _speaker_label: Label
var _body_label: Label
var _hint_label: Label
var _choices_box: VBoxContainer
var _choice_count := 0
var _chosen := -1
var _type_tween: Tween


func _ready() -> void:
	layer = 95
	_build_ui()
	_root.visible = false


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.16
	panel.anchor_right = 0.84
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_top = -290.0
	panel.offset_bottom = -44.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.03, 0.05, 0.9)
	sb.border_color = Color(0.72, 0.58, 0.25, 0.75)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 26.0
	sb.content_margin_right = 26.0
	sb.content_margin_top = 18.0
	sb.content_margin_bottom = 16.0
	panel.add_theme_stylebox_override("panel", sb)
	_root.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	_speaker_label = Label.new()
	_speaker_label.add_theme_font_size_override("font_size", 18)
	_speaker_label.add_theme_color_override("font_color", Color(0.9, 0.74, 0.36))
	vbox.add_child(_speaker_label)

	_body_label = Label.new()
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.custom_minimum_size = Vector2(0, 96)
	_body_label.add_theme_font_size_override("font_size", 22)
	_body_label.add_theme_color_override("font_color", Color(0.92, 0.9, 0.86))
	vbox.add_child(_body_label)

	_hint_label = Label.new()
	_hint_label.text = "[E]"
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_label.add_theme_font_size_override("font_size", 15)
	_hint_label.add_theme_color_override("font_color", Color(0.55, 0.55, 0.6))
	vbox.add_child(_hint_label)

	_choices_box = VBoxContainer.new()
	_choices_box.add_theme_constant_override("separation", 4)
	vbox.add_child(_choices_box)


## Plays a sequence of lines: {"speaker": String, "text": String}. Awaitable.
func start(lines: Array) -> void:
	if lines.is_empty():
		return
	_root.visible = true
	for line in lines:
		await _play_line(str(line.get("speaker", "")), str(line.get("text", "")))
	_root.visible = false
	dialogue_finished.emit()


## Shows a prompt with clickable/number-key choices and returns the index.
func ask(text: String, options: Array) -> int:
	_root.visible = true
	_speaker_label.text = ""
	_body_label.text = text
	_body_label.visible_characters = -1
	_hint_label.text = ""

	var prev_mode := Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for child in _choices_box.get_children():
		child.queue_free()

	_choice_count = options.size()
	_chosen = -1
	var buttons: Array[Button] = []
	for i in options.size():
		var btn := Button.new()
		btn.text = "%d.  %s" % [i + 1, str(options[i])]
		var idx := i
		btn.pressed.connect(func() -> void: _choose(idx))
		# The default focus ring reads poorly against this panel's dark
		# background; give it an explicit high-contrast border in the same
		# gold accent used elsewhere in the UI.
		var focus_sb := StyleBoxFlat.new()
		focus_sb.bg_color = Color(0.08, 0.08, 0.1, 0.95)
		focus_sb.border_color = Color(0.9, 0.74, 0.36)
		focus_sb.set_border_width_all(2)
		focus_sb.set_corner_radius_all(6)
		btn.add_theme_stylebox_override("focus", focus_sb)
		_choices_box.add_child(btn)
		buttons.append(btn)
	# VBoxContainer's automatic focus-neighbor resolution is geometry-based
	# and already keeps Up/Down/Tab sane top-to-bottom here, but the order is
	# wired explicitly too so it stays correct regardless of layout changes.
	for i in buttons.size():
		if i > 0:
			buttons[i].focus_neighbor_top = buttons[i].get_path_to(buttons[i - 1])
			buttons[i].focus_previous = buttons[i].get_path_to(buttons[i - 1])
		if i < buttons.size() - 1:
			buttons[i].focus_neighbor_bottom = buttons[i].get_path_to(buttons[i + 1])
			buttons[i].focus_next = buttons[i].get_path_to(buttons[i + 1])
	buttons[0].grab_focus()

	while _chosen < 0:
		await get_tree().process_frame

	for child in _choices_box.get_children():
		child.queue_free()
	_choice_count = 0
	Input.mouse_mode = prev_mode
	_root.visible = false
	choice_selected.emit(_chosen)
	return _chosen


func _choose(index: int) -> void:
	if _chosen < 0 and index >= 0 and index < _choice_count:
		_chosen = index


func _unhandled_input(event: InputEvent) -> void:
	if _choice_count == 0:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var num: int = (event as InputEventKey).keycode - KEY_1
		if num >= 0 and num < _choice_count:
			_choose(num)


func _play_line(speaker: String, text: String) -> void:
	_speaker_label.text = speaker
	_body_label.text = text
	_hint_label.text = ""
	_body_label.visible_characters = 0
	var total := text.length()
	if _type_tween != null and _type_tween.is_valid():
		_type_tween.kill()
	_type_tween = create_tween()
	_type_tween.tween_property(_body_label, "visible_characters", total, total * CHAR_TIME)

	# Wait for typing to finish, allowing a press to skip ahead.
	while _body_label.visible_characters >= 0 and _body_label.visible_characters < total:
		await get_tree().process_frame
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("skip_cutscene"):
			if _type_tween != null and _type_tween.is_valid():
				_type_tween.kill()
			_body_label.visible_characters = -1
			break

	# Then wait for an advance press.
	await get_tree().create_timer(0.12).timeout
	_hint_label.text = "[E]"
	while true:
		await get_tree().process_frame
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("skip_cutscene"):
			break
