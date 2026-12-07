extends Node3D
## The Lost Ending (bowing to the idol). A red-lit montage of everything the
## "easy path" delivers — and everything it takes.

var _sigil: Polygon2D
var _vignette: ColorRect
var _mark_label: Label


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_build_ui()
	AudioManager.stop_music(0.3)
	_run()


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)

	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.005, 0.005)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)

	_vignette = ColorRect.new()
	_vignette.color = Color(0.35, 0.02, 0.02, 0.22)
	_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_vignette)
	var pulse := create_tween().set_loops()
	pulse.tween_property(_vignette, "color:a", 0.34, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pulse.tween_property(_vignette, "color:a", 0.22, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	_sigil = Polygon2D.new()
	_sigil.polygon = _star_points(6, 60.0, 26.0)
	_sigil.color = Color(0.75, 0.1, 0.08, 0.9)
	_sigil.position = Vector2(640, 300)
	_sigil.scale = Vector2(0.2, 0.2)
	layer.add_child(_sigil)
	var grow := create_tween().set_loops()
	grow.tween_property(_sigil, "rotation_degrees", 360.0, 40.0)

	_mark_label = Label.new()
	_mark_label.text = "THE COVENANT\nBAAL\n\nMARKED ON THE ARM"
	_mark_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mark_label.position = Vector2(480, 390)
	_mark_label.size = Vector2(320, 130)
	_mark_label.add_theme_font_size_override("font_size", 18)
	_mark_label.add_theme_color_override("font_color", Color(0.78, 0.2, 0.12, 0.9))
	layer.add_child(_mark_label)


func _star_points(points: int, outer: float, inner: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in points * 2:
		var ang := TAU * float(i) / float(points * 2) - PI * 0.5
		var r := outer if i % 2 == 0 else inner
		pts.append(Vector2(cos(ang) * r, sin(ang) * r))
	return pts


func _run() -> void:
	SceneRouter.force_black()
	await get_tree().create_timer(1.6).timeout
	await SceneRouter.fade_in_async(2.0)

	# Carry the covenant's grey, slowed-down shock into the opening beat, then
	# let color and normal time return as the red montage begins.
	await get_tree().create_timer(1.4).timeout
	ScreenEffects.release_covenant_freeze(2.5)

	var beats := [
		["You bowed. The gold closed its covenant around your arm.", 3.8],
		["The mark looked like a six-pointed star — familiar at first glance, wrong when you stared.", 4.6],
		["At dawn, rescuers found you beside the road. They called it a miracle.", 4.0],
		["The first years were everything Baal promised: a home, a wedding, children laughing in the yard.", 5.0],
		["Then the arguments began. Not one great betrayal — a thousand small absences.", 4.6],
		["The divorce papers fit in one envelope. The mark did not fade.", 4.2],
		["Your children learned to visit on schedules. Then they learned to stop asking you to come.", 4.8],
		["Your health failed in slow, expensive chapters: pain, pills, fluorescent waiting rooms.", 4.6],
		["A doctor said the exhaustion was physical. Another said it was in your mind.", 4.2],
		["The mental hospital had a clean bed and no windows. You told them about the gold statue.", 4.5],
		["They wrote a word in your chart. Nobody wrote Baal.", 3.8],
		["Years passed. Friends became names you were afraid to call. The house became very quiet.", 4.8],
		["You had been rescued from the forest. Everything you were promised was delivered.", 4.6],
		["None of it was what you needed. The covenant gave you a life, but not a home inside it.", 4.8],
	]
	for beat in beats:
		Subtitles.show_line(str(beat[0]), float(beat[1]))
		await get_tree().create_timer(float(beat[1]) + 0.6).timeout
		if not is_inside_tree():
			return

	Subtitles.show_line("ENARA means light. You chose the dark that glitters.", 5.0)
	await get_tree().create_timer(5.6).timeout
	if not is_inside_tree():
		return

	Subtitles.show_line("And yet the door you bowed at was never the only door. Even from here, you could fall again — and rise again.", 5.4)
	await get_tree().create_timer(6.0).timeout
	if not is_inside_tree():
		return

	Subtitles.hide_line()
	await SceneRouter.fade_out_async(2.0)
	ScreenEffects.reset()
	SaveSystem.delete_save()
	GameState.current_chapter = "boot"
	SceneRouter.goto_scene("res://scenes/boot/boot.tscn")
