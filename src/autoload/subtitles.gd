extends CanvasLayer
## Cinematic bottom-of-screen subtitle line with timed auto-clear.
##
## Autoloaded as `Subtitles`. Chapters call `show_line` (fire-and-forget);
## ChapterBase.say_wait wraps it with an await for cutscene pacing.

const BASE_FONT_SIZE := 25

var _label: Label
var _bg: ColorRect
var _clear_tween: Tween


func _ready() -> void:
	layer = 90

	_bg = ColorRect.new()
	_bg.color = Color(0, 0, 0, 0.0)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_bg.offset_left = 100.0
	_bg.offset_right = -100.0
	_bg.offset_top = -138.0
	_bg.offset_bottom = -48.0
	_bg.visible = false
	add_child(_bg)

	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_label.offset_left = 120.0
	_label.offset_right = -120.0
	_label.offset_top = -130.0
	_label.offset_bottom = -56.0
	_label.add_theme_color_override("font_color", Color(0.93, 0.9, 0.84))
	_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_label.add_theme_constant_override("shadow_offset_x", 1)
	_label.add_theme_constant_override("shadow_offset_y", 2)
	_label.modulate.a = 0.0
	add_child(_label)
	apply_settings()


## Re-reads "subtitle_size" and "subtitle_bg_opacity" from GameState.settings
## and applies them live. Called on ready, and again by the settings panels
## whenever either value changes so the effect is visible immediately.
func apply_settings() -> void:
	var scale: float = GameState.settings.get("subtitle_size", 1.0)
	_label.add_theme_font_size_override("font_size", int(BASE_FONT_SIZE * scale))
	var opacity: float = GameState.settings.get("subtitle_bg_opacity", 0.0)
	_bg.color = Color(0, 0, 0, opacity)
	_bg.visible = opacity > 0.0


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
