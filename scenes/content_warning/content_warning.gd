class_name ContentWarning
extends Control
## One-time content-warning gate, shown before the main menu on a fresh
## install. Gated by `GameState.settings["seen_content_warning"]`.
##
## Gating approach: `project.godot`'s `run/main_scene` points here instead of
## at `boot.tscn` directly, and this scene immediately hands off to
## `boot.tscn` when the flag is already set. That keeps `boot.gd` itself
## completely unaware of this screen, and keeps "have we shown this yet" in
## exactly one place — a branch added to the *start* of boot.gd's `_ready()`
## would have worked too, but every future edit to boot.gd's `_ready()` would
## then need to remember to keep it first and keep it correct. `boot.gd`'s
## permanent "Content Notes" menu button reopens `WARNING_TEXT` directly as a
## read-only dialog and does not route through this scene at all, since a
## re-view should never be able to re-trigger the gate.

const WARNING_TEXT := "Enara is a story about falling and finding your way back. Before you begin, a few things worth naming plainly:

• A vision sequence depicts a noose in an attic, evoking despair and depressive imagery. It is not graphic, but it is direct.

• There are jump-scare-adjacent horror beats and moments of dread throughout.

• The game engages spiritual and religious themes with real intensity, including confrontations with doubt and with forces framed as demonic.

None of this is here for shock value — it's part of a story about grief and hope. If any of it isn't right for you tonight, that's okay."

var _btn: Button


func _ready() -> void:
	if GameState.settings.get("seen_content_warning", false):
		get_tree().change_scene_to_file("res://scenes/boot/boot.tscn")
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build_ui()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.022, 0.04)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.04, 0.07, 0.97)
	sb.border_color = Color(0.72, 0.58, 0.25, 0.8)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 46.0
	sb.content_margin_right = 46.0
	sb.content_margin_top = 32.0
	sb.content_margin_bottom = 32.0
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(560, 0)
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "Before You Begin"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.9, 0.74, 0.36))
	vbox.add_child(title)

	var body := Label.new()
	body.text = WARNING_TEXT
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 16)
	body.add_theme_color_override("font_color", Color(0.9, 0.88, 0.84))
	vbox.add_child(body)

	_btn = Button.new()
	_btn.text = "I Understand — Continue"
	_btn.custom_minimum_size = Vector2(0, 46)
	_btn.pressed.connect(_on_continue)
	vbox.add_child(_btn)
	_btn.grab_focus()


func _on_continue() -> void:
	GameState.settings["seen_content_warning"] = true
	SaveSystem.save_game()
	SceneRouter.goto_scene("res://scenes/boot/boot.tscn")
