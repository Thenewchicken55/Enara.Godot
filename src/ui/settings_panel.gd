class_name SettingsPanelBuilder
extends RefCounted
## Shared row-builders for settings panels.
##
## `boot.gd` (main menu) and `pause_menu.gd` (in-game Esc overlay) each show a
## settings panel with the same kinds of rows — a button, a labeled slider, a
## labeled option dropdown, a labeled on/off toggle, and a key-rebind row —
## just with mostly-different lists of which rows appear. This class holds
## exactly one implementation of each row shape so neither caller duplicates
## Control-building code; the two files keep their own *lists* of settings
## (which rows, in which order, with which callbacks) since those legitimately
## differ between the main menu and the pause overlay.
##
## Pure builder, no instance state — every method is static. Callers own and
## lay out the returned Controls however fits their panel.

const ACCENT_GOLD := Color(0.9, 0.74, 0.36)
const LABEL_FONT_SIZE := 15


## A full-width action button, e.g. "Resume" or "Toggle Fullscreen".
static func make_button(text: String, action: Callable, min_height := 38.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, min_height)
	b.pressed.connect(action)
	return b


## A "Label ─────── HSlider" row. `on_change(value: float)` fires live as the
## slider is dragged, matching how volume/sensitivity sliders already behave.
static func make_slider_row(label_text: String, initial: float, on_change: Callable,
		min_value := 0.0, max_value := 1.0, step := 0.05, label_width := 170.0) -> HBoxContainer:
	var row := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(label_width, 0)
	lbl.add_theme_font_size_override("font_size", LABEL_FONT_SIZE)
	row.add_child(lbl)
	var slider := HSlider.new()
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = step
	slider.value = initial
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(on_change)
	row.add_child(slider)
	return row


## A "Label ─────── CheckButton" row for a boolean setting.
## `on_change(value: bool)` fires on toggle.
static func make_toggle_row(label_text: String, initial: bool, on_change: Callable,
		label_width := 170.0) -> HBoxContainer:
	var row := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(label_width, 0)
	lbl.add_theme_font_size_override("font_size", LABEL_FONT_SIZE)
	row.add_child(lbl)
	var chk := CheckButton.new()
	chk.button_pressed = initial
	chk.toggled.connect(on_change)
	row.add_child(chk)
	return row


## A "Label ─────── OptionButton" row over an arbitrary string enum.
## `display_options[i]` is shown in the dropdown; `values[i]` is the matching
## value passed to `on_change(value)` and used to preselect `current_value`.
static func make_option_row(label_text: String, display_options: Array, values: Array,
		current_value, on_change: Callable, label_width := 170.0) -> HBoxContainer:
	var row := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(label_width, 0)
	lbl.add_theme_font_size_override("font_size", LABEL_FONT_SIZE)
	row.add_child(lbl)
	var opt := OptionButton.new()
	for d in display_options:
		opt.add_item(str(d))
	var idx: int = values.find(current_value)
	opt.select(idx if idx >= 0 else 0)
	opt.item_selected.connect(func(i: int) -> void: on_change.call(values[i]))
	row.add_child(opt)
	return row


## The Low/Medium/High graphics quality row shared by both settings panels.
static func make_graphics_quality_row(label_width := 170.0) -> HBoxContainer:
	var current: String = GameState.settings.get("graphics_quality", "high")
	return make_option_row("Graphics Quality", ["Low", "Medium", "High"], Graphics.LEVELS,
			current, func(v: String) -> void: Graphics.apply(v), label_width)


## The colorblind-friendly / high-contrast post-process row.
static func make_color_mode_row(label_width := 170.0) -> HBoxContainer:
	var current: String = GameState.settings.get("color_mode", "off")
	var display := ["Off", "Protanopia", "Deuteranopia", "Tritanopia", "High Contrast"]
	return make_option_row("Color Mode", display, ScreenEffects.COLOR_MODES, current,
			func(v: String) -> void:
				GameState.settings["color_mode"] = v
				ScreenEffects.set_color_mode(v),
			label_width)


## A full "Key Bindings" section: a heading plus one `RebindRow` per
## `GameState.REBINDABLE_ACTIONS`, each capturing its own next key press.
static func make_rebind_section(label_width := 170.0) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var heading := Label.new()
	heading.text = "Key Bindings"
	heading.add_theme_font_size_override("font_size", 16)
	heading.add_theme_color_override("font_color", ACCENT_GOLD)
	box.add_child(heading)
	for action in GameState.REBINDABLE_ACTIONS:
		var display: String = GameState.ACTION_DISPLAY_NAMES.get(String(action), String(action))
		box.add_child(RebindRow.new(action, display, label_width))
	return box


## One "Action Name  [ current key ]" row with a button that arms capture of
## the next physical key press and rebinds the action to it immediately
## (via `GameState.rebind_action`), including persisting it to disk.
class RebindRow:
	extends HBoxContainer

	var action_name: StringName
	var _key_btn: Button
	var _listening := false

	func _init(action: StringName, display_name: String, label_width := 170.0) -> void:
		action_name = action
		var lbl := Label.new()
		lbl.text = display_name
		lbl.custom_minimum_size = Vector2(label_width, 0)
		lbl.add_theme_font_size_override("font_size", SettingsPanelBuilder.LABEL_FONT_SIZE)
		add_child(lbl)
		_key_btn = Button.new()
		_key_btn.custom_minimum_size = Vector2(150, 32)
		_key_btn.text = _current_key_label()
		_key_btn.pressed.connect(_start_listening)
		add_child(_key_btn)

	func _current_key_label() -> String:
		var events := InputMap.action_get_events(action_name)
		if events.is_empty() or not (events[0] is InputEventKey):
			return "—"
		return OS.get_keycode_string((events[0] as InputEventKey).physical_keycode)

	func _start_listening() -> void:
		_listening = true
		_key_btn.text = "Press a key…"

	func _unhandled_input(event: InputEvent) -> void:
		if not _listening:
			return
		if event is InputEventKey and event.pressed and not event.echo:
			var keycode: int = (event as InputEventKey).physical_keycode
			_listening = false
			GameState.rebind_action(action_name, keycode)
			_key_btn.text = _current_key_label()
			get_viewport().set_input_as_handled()
