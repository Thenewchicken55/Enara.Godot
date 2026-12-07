extends CanvasLayer
## Quick-time event prompts — the Jesus Prayer loop of Chapter 1.
##
## Autoloaded as `QTEManager`. `run_qte` is awaited by chapters; it shows a
## shrinking timer bar and resolves on the right key (or any key), a wrong
## key, or a timeout.

signal qte_finished(success: bool)

const KEY_POOL: Array[int] = [
	KEY_R, KEY_T, KEY_Y, KEY_U, KEY_F, KEY_G, KEY_H, KEY_J, KEY_V, KEY_B, KEY_N,
]

var _active := false
var _target_key := KEY_R
var _any_key := false
var _result := false
var _time_limit := 1.6
var _elapsed := 0.0

var _root: Control
var _hint_label: Label
var _key_label: Label
var _bar: ProgressBar


func _ready() -> void:
	layer = 96
	_build_ui()
	_root.visible = false


func _build_ui() -> void:
	_root = CenterContainer.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.02, 0.04, 0.82)
	sb.border_color = Color(0.72, 0.58, 0.25, 0.8)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 34.0
	sb.content_margin_right = 34.0
	sb.content_margin_top = 20.0
	sb.content_margin_bottom = 22.0
	panel.add_theme_stylebox_override("panel", sb)
	_root.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	_hint_label = Label.new()
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.add_theme_font_size_override("font_size", 17)
	_hint_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.75))
	vbox.add_child(_hint_label)

	_key_label = Label.new()
	_key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_key_label.add_theme_font_size_override("font_size", 58)
	_key_label.add_theme_color_override("font_color", Color(0.95, 0.83, 0.45))
	vbox.add_child(_key_label)

	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(320, 12)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.85, 0.66, 0.28)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.1, 0.1, 0.13)
	back.set_corner_radius_all(4)
	_bar.add_theme_stylebox_override("fill", fill)
	_bar.add_theme_stylebox_override("background", back)
	vbox.add_child(_bar)


## Runs one quick-time event and returns whether it was hit in time.
## `any_key` prompts accept any key press (the "sometimes any key" beat).
## Two accessibility settings apply on top of the caller's request:
## `qte_time_multiplier` scales `time_limit`, and `qte_assist_mode`, when on,
## forces `any_key` behavior regardless of what the caller asked for.
func run_qte(time_limit := 1.6, any_key := false) -> bool:
	if _active:
		return false
	_active = true
	_result = false
	var multiplier: float = GameState.settings.get("qte_time_multiplier", 1.0)
	_time_limit = time_limit * multiplier
	_any_key = any_key or bool(GameState.settings.get("qte_assist_mode", false))
	_target_key = KEY_POOL.pick_random()
	_hint_label.text = "Whisper the prayer"
	_key_label.text = "ANY KEY" if _any_key else OS.get_keycode_string(_target_key)
	_bar.max_value = 1.0
	_bar.value = 1.0
	_root.modulate.a = 0.0
	_root.visible = true
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.12)
	_elapsed = 0.0
	while _elapsed < _time_limit and _active:
		await get_tree().process_frame
		_elapsed += get_process_delta_time()
		_bar.value = clampf(1.0 - _elapsed / _time_limit, 0.0, 1.0)
	var success := _result
	_active = false
	_root.visible = false
	qte_finished.emit(success)
	return success


func _input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			return
		_result = _any_key or event.physical_keycode == _target_key
		_active = false
