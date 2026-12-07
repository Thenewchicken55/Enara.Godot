class_name ProcMat
## Factory for shared StandardMaterial3D instances, cached by parameter set.
##
## Everything visual in Enara is built from these few materials plus dynamic
## lighting; see docs/ARCHITECTURE.md for the art-direction rationale. Each
## surface type also checks `res://assets/textures/<key>.{png,jpg,webp}` for a
## real drop-in texture — see `textured()` — falling back to a flat color.

static var _cache := {}

const TEXTURE_DIR := "res://assets/textures/"
const TEXTURE_EXTENSIONS := ["png", "jpg", "jpeg", "webp"]


static func flat(color: Color, rough := 0.95, metal := 0.0) -> StandardMaterial3D:
	var key := "flat_%s_%.2f_%.2f" % [color.to_html(), rough, metal]
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = rough
		m.metallic = metal
		_cache[key] = m
	return _cache[key]


## A tiling material that uses `res://assets/textures/<name>.*` when present,
## otherwise falls back to a flat color — the same drop-in pattern AudioManager
## uses for real sound files. `uv_scale` controls how many times the texture
## tiles across a 1x1m surface.
static func textured(name: String, fallback_color: Color, rough := 0.9, metal := 0.0, uv_scale := 0.5) -> StandardMaterial3D:
	var key := "tex_%s_%.2f_%.2f_%.3f" % [name, rough, metal, uv_scale]
	if _cache.has(key):
		return _cache[key]
	var tex := _find_texture(name)
	var m := StandardMaterial3D.new()
	if tex != null:
		m.albedo_texture = tex
		m.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
		m.uv1_triplanar = true
	else:
		m.albedo_color = fallback_color
	m.roughness = rough
	m.metallic = metal
	_cache[key] = m
	return m


static func _find_texture(name: String) -> Texture2D:
	for ext in TEXTURE_EXTENSIONS:
		var path := "%s%s.%s" % [TEXTURE_DIR, name, ext]
		if ResourceLoader.exists(path):
			var tex: Texture2D = load(path)
			if tex != null:
				return tex
	return null


static func emissive(color: Color, energy := 2.5) -> StandardMaterial3D:
	var key := "emis_%s_%.2f" % [color.to_html(), energy]
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = energy
		_cache[key] = m
	return _cache[key]


static func gold() -> StandardMaterial3D:
	var key := "gold"
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.85, 0.65, 0.2)
		m.metallic = 0.9
		m.roughness = 0.25
		m.emission_enabled = true
		m.emission = Color(0.35, 0.22, 0.05)
		m.emission_energy_multiplier = 0.6
		_cache[key] = m
	return _cache[key]


static func bark() -> StandardMaterial3D:
	return textured("bark", Color(0.09, 0.075, 0.06), 1.0, 0.0, 1.2)


static func foliage() -> StandardMaterial3D:
	return textured("foliage", Color(0.03, 0.05, 0.035), 1.0, 0.0, 1.0)


static func stone() -> StandardMaterial3D:
	return textured("stone", Color(0.28, 0.27, 0.26), 0.95, 0.0, 0.4)


static func dark_stone() -> StandardMaterial3D:
	return textured("dark_stone", Color(0.12, 0.115, 0.115), 1.0, 0.0, 0.4)


static func snow() -> StandardMaterial3D:
	return textured("snow", Color(0.75, 0.78, 0.85), 0.7, 0.0, 0.3)


static func asphalt() -> StandardMaterial3D:
	return textured("asphalt", Color(0.055, 0.055, 0.06), 0.9, 0.0, 0.6)


static func dirt_trail() -> StandardMaterial3D:
	return textured("dirt", Color(0.11, 0.085, 0.06), 1.0, 0.0, 0.5)


static func wood() -> StandardMaterial3D:
	return textured("wood", Color(0.23, 0.15, 0.09), 0.9, 0.0, 0.8)


static func rust() -> StandardMaterial3D:
	return flat(Color(0.18, 0.12, 0.09), 0.85, 0.3)


static func robe(color: Color) -> StandardMaterial3D:
	return flat(color, 0.95)


static func holy_light() -> StandardMaterial3D:
	return emissive(Color(1.0, 0.97, 0.88), 5.0)


# ------------------------------------------------------------- terrain fx ---

## Mottled organic ground: broken up with noise so it reads as real terrain
## instead of a single flat color, at any size, with no visible tiling seam.
##
## `style` branches the fragment shader to overlay a variant pattern on top of
## the same base/accent noise blend, after everything else is computed:
## "forest" (default — no overlay, pixel-identical to the original shader),
## "hardpan" (a cracked, sun-baked ground for Babel's dusty valley), or
## "flagstone" (paving-stone joint lines for the monastery courtyard).
static func ground_terrain(base: Color, accent: Color, style := "forest") -> ShaderMaterial:
	var key := "terrain_%s_%s_%s" % [base.to_html(), accent.to_html(), style]
	if _cache.has(key):
		return _cache[key]
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 base_color : source_color;
uniform vec3 accent_color : source_color;
uniform sampler2D grass_tex : source_color, hint_default_black;
uniform bool use_texture = false;
uniform float tex_scale = 0.12;
uniform int style_mode = 0; // 0 = forest (none), 1 = hardpan, 2 = flagstone

varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(a, b, u.x) + (c - a) * u.y * (1.0 - u.x) + (d - b) * u.x * u.y;
}
float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.55;
	for (int i = 0; i < 4; i++) {
		v += amp * value_noise(p);
		p *= 2.03;
		amp *= 0.52;
	}
	return v;
}
// Worley/cellular F2-F1 edge distance: near zero right at a cell boundary,
// growing toward each cell's center — a cheap way to draw a crack/joint
// network without a texture.
float worley_edge(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float f1 = 8.0;
	float f2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 neighbor = vec2(float(x), float(y));
			vec2 point = neighbor + vec2(hash(i + neighbor), hash(i + neighbor + vec2(7.2, 3.1))) - f;
			float d = length(point);
			if (d < f1) {
				f2 = f1;
				f1 = d;
			} else if (d < f2) {
				f2 = d;
			}
		}
	}
	return f2 - f1;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = fbm(world_pos.xz * 0.28);
	float fine = value_noise(world_pos.xz * 3.4) * 0.15;
	vec3 col;
	if (use_texture) {
		vec3 tex_a = texture(grass_tex, world_pos.xz * tex_scale).rgb;
		vec3 tex_b = texture(grass_tex, world_pos.xz * tex_scale * 2.7 + 13.7).rgb;
		col = mix(tex_a, tex_b, 0.5) * mix(base_color, accent_color, n) * 2.2;
	} else {
		col = mix(base_color * 0.82, accent_color, clamp(n + fine, 0.0, 1.0));
		float speck = step(0.988, hash(floor(world_pos.xz * 7.0)));
		col += speck * 0.05;
	}

	if (style_mode == 1) {
		// Hardpan: a coarse cracked-plate network darkening the seams
		// between dry cells, plus an overall dust-lightened cast.
		float crack = 1.0 - smoothstep(0.0, 0.05, worley_edge(world_pos.xz * 0.22));
		col = mix(col, col * 0.22, crack);
		col = mix(col, col * 1.22 + vec3(0.03, 0.024, 0.015), 0.4);
	} else if (style_mode == 2) {
		// Flagstone: rectilinear paving joints, staggered like brick courses,
		// darker at the mortar lines between broad flat stones.
		vec2 fp = world_pos.xz * 0.35;
		fp.x += mod(floor(fp.y), 2.0) * 0.5;
		vec2 fw = fract(fp);
		float joint = min(min(fw.x, 1.0 - fw.x), min(fw.y, 1.0 - fw.y));
		float line = 1.0 - smoothstep(0.02, 0.05, joint);
		col = mix(col, col * 0.3, line);
	}

	ALBEDO = col;
	// Vary roughness with the same noise so the surface catches moonlight
	// unevenly instead of reading as one flat matte plane.
	ROUGHNESS = clamp(0.88 + fine * 0.6, 0.6, 1.0);
	METALLIC = 0.0;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("base_color", base)
	mat.set_shader_parameter("accent_color", accent)
	var style_mode := 0
	match style:
		"hardpan":
			style_mode = 1
		"flagstone":
			style_mode = 2
	mat.set_shader_parameter("style_mode", style_mode)
	var tex := _find_texture("grass")
	if tex != null:
		mat.set_shader_parameter("grass_tex", tex)
		mat.set_shader_parameter("use_texture", true)
	_cache[key] = mat
	return mat


## A worn dirt path: lighter and smoother toward the center, with faint ruts,
## fading to the surrounding ground color at its edges.
static func trail_surface(base: Color, edge_color: Color) -> ShaderMaterial:
	var key := "trailsurf_%s_%s" % [base.to_html(), edge_color.to_html()]
	if _cache.has(key):
		return _cache[key]
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley;

uniform vec3 base_color : source_color;
uniform vec3 edge_color : source_color;
uniform sampler2D dirt_tex : source_color, hint_default_black;
uniform bool use_texture = false;

varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(a, b, u.x) + (c - a) * u.y * (1.0 - u.x) + (d - b) * u.x * u.y;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float edge = abs(UV.x - 0.5) * 2.0;
	float wear = smoothstep(1.0, 0.5, edge);
	float n = value_noise(world_pos.xz * 0.7) * 0.5 + value_noise(world_pos.xz * 2.6) * 0.3;
	vec3 col;
	if (use_texture) {
		vec3 tex_col = texture(dirt_tex, world_pos.xz * 0.15).rgb;
		col = tex_col * mix(edge_color, base_color, 1.4) * 1.6;
	} else {
		col = mix(edge_color, base_color, clamp(wear + n * 0.35, 0.0, 1.0));
	}
	float rut = smoothstep(0.07, 0.0, abs(edge - 0.32)) + smoothstep(0.07, 0.0, abs(edge - 0.66));
	col = mix(col, base_color * 0.65, rut * 0.4);
	ALBEDO = col;
	ROUGHNESS = 0.92;
	METALLIC = 0.0;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("base_color", base)
	mat.set_shader_parameter("edge_color", edge_color)
	var tex := _find_texture("dirt_path")
	if tex == null:
		tex = _find_texture("dirt")
	if tex != null:
		mat.set_shader_parameter("dirt_tex", tex)
		mat.set_shader_parameter("use_texture", true)
	_cache[key] = mat
	return mat
