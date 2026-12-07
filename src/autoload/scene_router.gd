extends Node
## Fade transitions between scenes plus a cutscene fast-forward.
##
## Autoloaded as `SceneRouter`. Chapters call `goto_scene` for black-fade
## transitions, or the fade helpers directly to control the curtain manually
## (e.g. opening a chapter already in darkness).

var cutscene_mode := false
var time_scale_locked := false

var _fade_rect: ColorRect


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color.BLACK
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_rect.modulate.a = 0.0
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade_rect)


func _process(_delta: float) -> void:
	if time_scale_locked:
		return
	var want := 4.0 if (cutscene_mode and Input.is_action_pressed("skip_cutscene")) else 1.0
	if Engine.time_scale != want:
		Engine.time_scale = want


## Fades to black, changes scene, then fades back in.
##
## If the scene change fails (bad/missing path), the player would otherwise
## be stranded on a black screen with no feedback; this logs the error and
## fades back in on the current (previous) scene instead.
func goto_scene(path: String, fade_out_time := 1.0, fade_in_time := 1.0) -> void:
	await fade_out_async(fade_out_time)
	var err := get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("SceneRouter: change_scene_to_file(%s) failed with error %d." % [path, err])
		await fade_in_async(fade_in_time)
		return
	await get_tree().process_frame
	await get_tree().process_frame
	await fade_in_async(fade_in_time)


## Changes scene while the screen is already black (no extra fades).
func change_now(path: String) -> void:
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame


func fade_out_async(duration := 1.0) -> void:
	var tw := create_tween()
	tw.tween_property(_fade_rect, "modulate:a", 1.0, duration)
	await tw.finished


func fade_in_async(duration := 1.0) -> void:
	var tw := create_tween()
	tw.tween_property(_fade_rect, "modulate:a", 0.0, duration)
	await tw.finished


## Forces the curtain fully closed right now (new chapters start dark).
func force_black() -> void:
	_fade_rect.modulate.a = 1.0


## Curtain color can become white for the hospital transition.
func set_fade_color(color: Color) -> void:
	_fade_rect.color = color
