class_name ProcMat
## Factory for shared StandardMaterial3D instances, cached by parameter set.
##
## Everything visual in Enara is built from these few materials plus dynamic
## lighting; see docs/ARCHITECTURE.md for the art-direction rationale.

static var _cache := {}


static func flat(color: Color, rough := 0.95, metal := 0.0) -> StandardMaterial3D:
	var key := "flat_%s_%.2f_%.2f" % [color.to_html(), rough, metal]
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = rough
		m.metallic = metal
		_cache[key] = m
	return _cache[key]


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
	return flat(Color(0.09, 0.075, 0.06), 1.0)


static func foliage() -> StandardMaterial3D:
	return flat(Color(0.03, 0.05, 0.035), 1.0)


static func stone() -> StandardMaterial3D:
	return flat(Color(0.28, 0.27, 0.26), 0.95)


static func dark_stone() -> StandardMaterial3D:
	return flat(Color(0.12, 0.115, 0.115), 1.0)


static func snow() -> StandardMaterial3D:
	return flat(Color(0.75, 0.78, 0.85), 0.7)


static func asphalt() -> StandardMaterial3D:
	return flat(Color(0.055, 0.055, 0.06), 0.9)


static func dirt_trail() -> StandardMaterial3D:
	return flat(Color(0.11, 0.085, 0.06), 1.0)


static func wood() -> StandardMaterial3D:
	return flat(Color(0.23, 0.15, 0.09), 0.9)


static func rust() -> StandardMaterial3D:
	return flat(Color(0.18, 0.12, 0.09), 0.85, 0.3)


static func robe(color: Color) -> StandardMaterial3D:
	return flat(color, 0.95)


static func holy_light() -> StandardMaterial3D:
	return emissive(Color(1.0, 0.97, 0.88), 5.0)
