extends CanvasLayer
## Cinematic bottom-of-screen subtitle line with timed auto-clear.
##
## Autoloaded as `Subtitles`. Chapters call `show_line` (fire-and-forget);
## ChapterBase.say_wait wraps it with an await for cutscene pacing.

var _label: Label
var _clear_tween: Tween


func _ready() -> void:
	layer = 90
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_label.offset_left = 120.0
	_label.offset_right = -120.0
	_label.offset_top = -130.0
	_label.offset_bottom = -56.0
	_label.add_theme_font_size_override("font_size", 25)
	_label.add_theme_color_override("font_color", Color(0.93, 0.9, 0.84))
	_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_label.add_theme_constant_override("shadow_offset_x", 1)
	_label.add_theme_constant_override("shadow_offset_y", 2)
	_label.modulate.a = 0.0
	add_child(_label)


## Shows a line that fades out on its own after `duration` seconds.
func show_line(text: String, duration := 3.5) -> void:
	if _clear_tween != null and _clear_tween.is_valid():
		_clear_tween.kill()
	_label.text = text
	_label.visible = true
	var tw := create_tween()
	tw.tween_property(_label, "modulate:a", 1.0, 0.22)
	_clear_tween = create_tween()
	_clear_tween.tween_interval(duration)
	_clear_tween.tween_property(_label, "modulate:a", 0.0, 0.55)


## Hides the current line immediately.
func hide_line() -> void:
	if _clear_tween != null and _clear_tween.is_valid():
		_clear_tween.kill()
	_label.visible = false
