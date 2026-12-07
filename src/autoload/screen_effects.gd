extends CanvasLayer
## Full-screen post effects: desaturation (for the idol's covenant), a warm
## divine flash (for encounters with beings of light), and an accessibility
## color-mode overlay (colorblind-friendly transforms / high contrast).
##
## Autoloaded as `ScreenEffects`. Sits above the world but below dialogue/UI.

## `color_mode` setting values, in the order the shader's uniform int expects.
const COLOR_MODES := ["off", "protanopia", "deuteranopia", "tritanopia", "high_contrast"]

var _rect: ColorRect
var _mat: ShaderMaterial
var _flash: ColorRect


func _ready() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS

	# The GL Compatibility renderer (used for broad hardware support) needs an
	# explicit backbuffer copy for a canvas shader to read the screen; Forward+
	# does this automatically, but this keeps the effect working on both.
	var backbuffer := BackBufferCopy.new()
	backbuffer.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(backbuffer)

	_rect = ColorRect.new()
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;

uniform float grayscale : hint_range(0.0, 1.0) = 0.0;
uniform float vignette : hint_range(0.0, 1.0) = 0.0;
uniform int color_mode : hint_range(0, 4) = 0;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;

void fragment() {
	vec4 tex = texture(screen_tex, SCREEN_UV);
	float gray = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 col = mix(tex.rgb, vec3(gray) * 1.05, grayscale);

	// Accessibility color-mode transform: colorblind-friendly simulations
	// re-map hue toward distinguishable channels, and high-contrast pushes
	// values away from mid-gray.
	//
	// NOTE: these are written as explicit column vectors, not the 9-scalar
	// mat3(...) form. Godot 4's shading language has no 9-scalar mat3
	// constructor -- using one fails the whole shader with "No matching
	// constructor found for: 'mat3'", which silently killed the grayscale
	// and vignette uniforms too. Each vec3 below is one COLUMN, so the
	// per-channel maths is unchanged from the standard protan/deutan/tritan
	// matrices.
	if (color_mode == 1) {
		mat3 m = mat3(
			vec3(0.567, 0.558, 0.000),
			vec3(0.433, 0.442, 0.242),
			vec3(0.000, 0.000, 0.758));
		col = m * col;
	} else if (color_mode == 2) {
		mat3 m = mat3(
			vec3(0.625, 0.700, 0.000),
			vec3(0.375, 0.300, 0.300),
			vec3(0.000, 0.000, 0.700));
		col = m * col;
	} else if (color_mode == 3) {
		mat3 m = mat3(
			vec3(0.950, 0.000, 0.000),
			vec3(0.050, 0.433, 0.475),
			vec3(0.000, 0.567, 0.525));
		col = m * col;
	} else if (color_mode == 4) {
		col = clamp((col - 0.5) * 1.6 + 0.5, 0.0, 1.0);
	}

	float d = distance(SCREEN_UV, vec2(0.5));
	col *= 1.0 - vignette * smoothstep(0.25, 0.75, d);
	COLOR = vec4(col, 1.0);
}
"""
	_mat = ShaderMaterial.new()
	_mat.shader = shader
	_rect.material = _mat
	add_child(_rect)

	_flash = ColorRect.new()
	_flash.color = Color(1.0, 0.96, 0.82, 0.0)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)


## Slowly desaturates the screen and slows time — used for the idol's covenant.
func begin_covenant_freeze(duration := 1.4, time_scale := 0.35) -> void:
	SceneRouter.time_scale_locked = true
	Engine.time_scale = time_scale
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_IDLE)
	tw.tween_property(_mat, "shader_parameter/grayscale", 1.0, duration)


## Returns color and normal time over `duration` seconds.
func release_covenant_freeze(duration := 2.0) -> void:
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_IDLE)
	tw.tween_property(_mat, "shader_parameter/grayscale", 0.0, duration)
	tw.parallel().tween_method(_set_time_scale, Engine.time_scale, 1.0, duration)
	tw.tween_callback(func() -> void: SceneRouter.time_scale_locked = false)


func _set_time_scale(v: float) -> void:
	Engine.time_scale = v


## Immediately clears every effect. Called when returning to the main menu.
## The color-mode overlay is a standing accessibility preference rather than
## a transient story effect, so it is deliberately left alone here.
func reset() -> void:
	Engine.time_scale = 1.0
	if _mat != null:
		_mat.set_shader_parameter("grayscale", 0.0)
		_mat.set_shader_parameter("vignette", 0.0)
	if _flash != null:
		_flash.color.a = 0.0


## Applies a colorblind-friendly or high-contrast post-process transform.
## Called by the settings panels; persisting the choice into
## `GameState.settings["color_mode"]` is the caller's responsibility.
func set_color_mode(mode: String) -> void:
	var idx := COLOR_MODES.find(mode)
	if idx < 0:
		idx = 0
	if _mat != null:
		_mat.set_shader_parameter("color_mode", idx)


## A bright warm flash — a being of light appearing, "glowing like the sun".
func divine_flash(strength := 0.85, duration := 1.6) -> void:
	flash(Color(1.0, 0.96, 0.82), strength, duration)


## A generic full-screen color flash that fades out. Gentled by the
## "reduce_motion" accessibility setting rather than removed outright, so
## there is still some visual feedback.
func flash(color: Color, strength := 0.85, duration := 1.6) -> void:
	if GameState.settings.get("reduce_motion", false):
		strength *= 0.5
		duration *= 0.7
	_flash.color = Color(color.r, color.g, color.b, strength)
	var tw := create_tween()
	tw.tween_property(_flash, "color:a", 0.0, duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


## A hard, brief hit-stop: near-freeze for a beat, then a snap back to normal
## speed — used for a car impact rather than the idol's slow fade. Uses
## real-time waits throughout since tweens/timers are themselves scaled by
## the very time_scale being animated here.
##
## With "reduce_motion" on, the hardest hit-stop freeze (the near-zero
## time_scale hold) is skipped entirely in favor of a milder, quicker slow
## motion beat, rather than removing the impact feedback altogether.
func impact_shock(freeze_duration := 0.09, recover_duration := 0.5) -> void:
	var reduce_motion: bool = GameState.settings.get("reduce_motion", false)
	var freeze_scale := 0.35 if reduce_motion else 0.05
	SceneRouter.time_scale_locked = true
	Engine.time_scale = freeze_scale
	if not reduce_motion:
		await get_tree().create_timer(freeze_duration, true, false, true).timeout
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_method(_set_time_scale, freeze_scale, 1.0, recover_duration * (0.6 if reduce_motion else 1.0))
	tw.tween_callback(func() -> void: SceneRouter.time_scale_locked = false)
