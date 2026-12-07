class_name ForestBuilder
## Static helpers that assemble Enara's 3D worlds from primitives at runtime.
##
## The art direction is "silhouettes in fog": near-black geometry, heavy
## atmospheric fog, and a handful of motivated lights. See docs/ARCHITECTURE.md.
##
## Trees/rocks/bushes prefer real drop-in models from `res://assets/models/`
## (see `_load_model_pool`) over the primitive fallback, recolored to this
## project's dark palette regardless of the source asset's own colors so a
## real model doesn't visually clash with everything built from ProcMat.

static var _mesh_cache := {}
static var _model_cache := {}
static var _unit_mesh_cache := {}


## Loads and recolors a GLB/scene model once (materials mutate the shared
## mesh resource, so every future instantiation already has the right
## colors), returning null if the file doesn't exist — callers fall back to
## the primitive version. `palette` materials apply to mesh surfaces by
## index, cycling if a model has more surfaces than palette entries.
static func _load_recolored_model(path: String, palette: Array) -> PackedScene:
	if _model_cache.has(path):
		return _model_cache[path]
	if not ResourceLoader.exists(path):
		_model_cache[path] = null
		return null
	var scene: PackedScene = load(path)
	var probe := scene.instantiate()
	for mi in probe.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		if mesh == null:
			continue
		for s in mesh.get_surface_count():
			mesh.surface_set_material(s, palette[s % palette.size()])
	probe.free()
	_model_cache[path] = scene
	return scene


## Instantiates a recolored model scaled so its own height matches
## `target_height` (Kenney's kit isn't built at a single consistent scale).
static func _place_model(parent: Node3D, scene: PackedScene, pos: Vector3, target_height: float, yaw_deg: float) -> Node3D:
	var inst: Node3D = scene.instantiate()
	parent.add_child(inst)
	inst.position = pos
	inst.rotation_degrees.y = yaw_deg
	var aabb := AABB()
	var first := true
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var mi3 := mi as MeshInstance3D
		var b: AABB = mi3.get_aabb()
		aabb = b if first else aabb.merge(b)
		first = false
	var native_height := maxf(aabb.size.y, 0.01)
	inst.scale = Vector3.ONE * (target_height / native_height)
	return inst


# ----------------------------------------------------------- environment ---

## Night atmosphere: a starlit sky, fog, subtle glow for the emissive props.
##
## `grade` selects a per-chapter color-grading palette for the ambient/fog
## tint and the sky's zenith/horizon colors (see `_night_palette`) — leaving
## it at the default reproduces the original single shared palette exactly,
## so every call site that doesn't pass one is unaffected.
static func night_environment(parent: Node3D, fog_density := 0.035, ambient_energy := 0.2, grade := "default") -> WorldEnvironment:
	var palette := _night_palette(grade)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = night_sky(grade)
	# Ambient comes from an explicit color, never the sky probe — keeps ground
	# and prop lighting predictable regardless of how the sky shader renders.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = palette.ambient
	env.ambient_light_energy = ambient_energy
	env.fog_enabled = true
	env.fog_light_color = palette.fog
	env.fog_density = fog_density
	env.fog_sky_affect = 1.0
	# Ground-hugging mist: thickest near the feet, thinning with height — a
	# cheap, renderer-agnostic depth cue that reads as "real damp night air"
	# rather than a uniform haze.
	env.fog_height = 2.2
	env.fog_height_density = -0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.5 * Graphics.glow_scale()
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.1
	# SSAO is a Forward+/Mobile feature; the GL Compatibility renderer (used for
	# broad hardware support) silently ignores it, so only enable where it works.
	env.ssao_enabled = Graphics.level != "low" and RenderingServer.get_current_rendering_method() != "gl_compatibility"
	env.ssao_intensity = 1.4
	we.environment = env
	parent.add_child(we)
	return we


## Per-chapter night color-grading palettes, keyed by `grade` name. "default"
## reproduces the original single shared palette bit-for-bit so every call
## site that doesn't request a grade keeps today's exact look.
##
## - "path1" (the Old Man): cold blue-violet, for a wintry, angel/devil-haunted
##   forest.
## - "path2" (Babel): warm dusty ochre haze, for a sun-baked valley town.
## - "path3" (the Monastery): pale incense-grey, for a hushed stone courtyard.
static func _night_palette(grade: String) -> Dictionary:
	match grade:
		"path1":
			return {
				"ambient": Color(0.4, 0.34, 0.66),
				"fog": Color(0.055, 0.045, 0.135),
				"zenith": Color(0.013, 0.009, 0.038),
				"horizon": Color(0.06, 0.048, 0.14),
				"star_tint": Color(0.85, 0.82, 1.0),
			}
		"path2":
			return {
				"ambient": Color(0.58, 0.44, 0.28),
				"fog": Color(0.15, 0.105, 0.06),
				"zenith": Color(0.035, 0.024, 0.013),
				"horizon": Color(0.14, 0.10, 0.05),
				"star_tint": Color(1.0, 0.9, 0.75),
			}
		"path3":
			return {
				"ambient": Color(0.52, 0.5, 0.48),
				"fog": Color(0.105, 0.10, 0.098),
				"zenith": Color(0.021, 0.021, 0.022),
				"horizon": Color(0.095, 0.092, 0.09),
				"star_tint": Color(0.95, 0.94, 0.9),
			}
		_:
			return {
				"ambient": Color(0.35, 0.42, 0.6),
				"fog": Color(0.05, 0.065, 0.11),
				"zenith": Color(0.008, 0.011, 0.026),
				"horizon": Color(0.05, 0.06, 0.10),
				"star_tint": Color(1.0, 1.0, 1.0),
			}


## Shared procedural night sky: a soft gradient plus a scattering of stars.
## One Sky (and shader) instance per `grade`, cached — the shader itself is
## identical across grades; only its zenith/horizon/star-tint uniforms differ,
## sourced from `_night_palette`.
static var _night_skies := {}
static func night_sky(grade := "default") -> Sky:
	if _night_skies.has(grade):
		return _night_skies[grade]
	var shader := Shader.new()
	shader.code = """
shader_type sky;

uniform vec3 zenith_color : source_color = vec3(0.008, 0.011, 0.026);
uniform vec3 horizon_color : source_color = vec3(0.05, 0.06, 0.10);
uniform vec3 star_tint : source_color = vec3(1.0, 1.0, 1.0);

void sky() {
	float horizon = smoothstep(-0.05, 0.2, EYEDIR.y);
	vec3 col = mix(horizon_color, zenith_color, horizon);

	vec2 p = EYEDIR.xz / max(0.05, abs(EYEDIR.y) + 0.15) * 3.0;
	float n = fract(sin(dot(floor(p * 140.0), vec2(12.9898, 78.233))) * 43758.5453);
	float star = step(0.9975, n) * smoothstep(-0.1, 0.35, EYEDIR.y);
	float tw = 0.6 + 0.4 * sin(TIME * 2.0 + n * 40.0);
	col += star_tint * star * tw * 0.9;

	float moon = smoothstep(0.997, 0.9995, dot(EYEDIR, normalize(vec3(0.45, 0.65, -0.6))));
	col += vec3(0.85, 0.9, 1.0) * moon * 1.4;

	COLOR = col;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var palette := _night_palette(grade)
	mat.set_shader_parameter("zenith_color", palette.zenith)
	mat.set_shader_parameter("horizon_color", palette.horizon)
	mat.set_shader_parameter("star_tint", palette.star_tint)
	var sky := Sky.new()
	sky.sky_material = mat
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	_night_skies[grade] = sky
	return sky


## Cold moonlight with shadows (disabled entirely on the "low" preset).
static func moonlight(parent: Node3D, energy := 0.25) -> DirectionalLight3D:
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(0.55, 0.65, 0.95)
	sun.light_energy = energy
	sun.shadow_enabled = Graphics.shadows_enabled()
	sun.rotation_degrees = Vector3(-38, 145, 0)
	parent.add_child(sun)
	return sun


# ---------------------------------------------------------------- terrain ---

## `style` selects a ground shader variant (see `ProcMat.ground_terrain`):
## "forest" (default, pixel-identical to the original single variant),
## "hardpan" (cracked, dust-baked ground), or "flagstone" (paved joint lines).
static func ground(parent: Node3D, size := Vector2(700, 700), color: Color = Color(0.045, 0.055, 0.04), style := "forest") -> StaticBody3D:
	var accent := color.lightened(0.18)
	return solid_box(parent, Vector3(0, -0.4, 0), Vector3(size.x, 0.8, size.y), ProcMat.ground_terrain(color, accent, style))


static func road(parent: Node3D, length := 400.0, width := 7.0) -> MeshInstance3D:
	return box(parent, Vector3(0, 0.02, -length * 0.5 + 30), Vector3(width, 0.08, length), ProcMat.asphalt())


static func trail(parent: Node3D, length := 380.0, width := 2.6) -> MeshInstance3D:
	var mat := ProcMat.trail_surface(Color(0.16, 0.12, 0.08), Color(0.045, 0.055, 0.04))
	return box(parent, Vector3(0, 0.015, -length * 0.5 + 10), Vector3(width, 0.06, length), mat)


## Two low stone curbs bordering the trail — a solid, unmistakable "this is a
## built path" silhouette, readable at a glance even in heavy fog, rather
## than relying on a texture/color difference alone.
static func trail_curbs(parent: Node3D, length := 380.0, width := 2.6) -> void:
	var mat := ProcMat.dark_stone()
	var start_z := -length * 0.5 + 10.0
	for side in [-1.0, 1.0]:
		box(parent, Vector3(side * (width * 0.5 + 0.12), 0.08, start_z), Vector3(0.16, 0.16, length), mat)


## Lit torch posts at intervals along the trail, alternating sides — the
## single most reliable way to say "go this way" through fog and darkness,
## independent of how the ground texture reads.
static func trail_markers(parent: Node3D, length := 380.0, width := 2.6, spacing := 20.0, seed_value := 1) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var start_z := 20.0
	var end_z := start_z - length
	var side := 1.0
	var z := start_z - 8.0
	while z > end_z:
		var post := Node3D.new()
		parent.add_child(post)
		post.position = Vector3(side * (width * 0.5 + 0.55), 0.0, z + rng.randf_range(-1.5, 1.5))
		box(post, Vector3(0, 0.9, 0), Vector3(0.1, 1.8, 0.1), ProcMat.wood())
		var flame := FlickerLight.new()
		flame.light_color = Color(1.0, 0.62, 0.28)
		flame.light_energy = 1.7
		flame.omni_range = 10.0
		flame.position = Vector3(0, 1.85, 0)
		post.add_child(flame)
		var ember := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.09
		sph.height = 0.18
		ember.mesh = sph
		ember.position = Vector3(0, 1.85, 0)
		ember.material_override = ProcMat.emissive(Color(1.0, 0.55, 0.2), 3.0)
		post.add_child(ember)
		side *= -1.0
		z -= spacing


# ------------------------------------------------------------------ flora ---

## Scatters trees AND ground-level undergrowth (bushes, rocks) so the forest
## reads as an actual forest floor, not empty flat terrain with sparse trunks.
##
## Renders through MultiMeshInstance3D (one draw call per mesh variant,
## GPU-instanced) rather than a scene node per plant — at forest density a
## node-per-tree approach would mean tens of thousands of Node3D/
## MeshInstance3D in the tree, each costing transform-update and draw-call
## overhead. Each variant's geometry is merged once into a single unit mesh
## (see `_unit_mesh_for`) and cached, so increasing density only grows the
## instance-transform buffers, not the scene tree.
static func scatter_trees(parent: Node3D, length := 300.0, corridor := 8.0, spacing := 2.4, seed_value := 1234) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var keep_chance := 0.86 * Graphics.density_scale()
	var undergrowth_chance := 0.6 * Graphics.density_scale()

	var tree_variants := _tree_variant_meshes()
	var rock_variants := _rock_variant_meshes()
	var bush_variants := _bush_variant_meshes()
	var tree_xforms := _new_xform_buckets(tree_variants.size())
	var rock_xforms := _new_xform_buckets(rock_variants.size())
	var bush_xforms := _new_xform_buckets(bush_variants.size())

	for z in range(20, -int(length) - 40, -int(spacing)):
		for side: float in [-1.0, 1.0]:
			var jitter_z := rng.randf_range(-spacing, spacing)
			# Trees cluster hard against the corridor edge (exponent > 2 biases
			# most of them within the first few meters) so the cleared trail
			# reads as an obvious route through a solid tree line, not an
			# equally-walkable open field with a stripe down the middle.
			if rng.randf() <= keep_chance:
				var dist := corridor + pow(rng.randf(), 2.6) * 30.0
				var pos := Vector3(side * dist, 0.0, float(z) + jitter_z)
				var idx := rng.randi() % tree_variants.size()
				tree_xforms[idx].append(_place_xform(pos, rng.randf_range(0.0, TAU), rng.randf_range(0.8, 1.9)))
			if rng.randf() <= undergrowth_chance:
				# Undergrowth is allowed closer to the path than trees, for a
				# felt sense of overgrowth crowding the edges of the corridor.
				var near_dist := corridor * 0.55 + rng.randf() * corridor * 0.9
				var upos := Vector3(side * near_dist, 0.0, float(z) + jitter_z * 0.7)
				if rng.randf() < 0.3:
					var idx := rng.randi() % rock_variants.size()
					var xf := _place_xform(upos, rng.randf_range(0.0, TAU), rng.randf_range(0.35, 0.85))
					xf.basis = xf.basis.rotated(xf.basis.x.normalized(), deg_to_rad(rng.randf_range(0.0, 40.0)))
					rock_xforms[idx].append(xf)
				else:
					var idx := rng.randi() % bush_variants.size()
					bush_xforms[idx].append(_place_xform(upos, rng.randf_range(0.0, TAU), rng.randf_range(0.6, 1.3)))

	_emit_multimeshes(parent, tree_variants, tree_xforms, 190.0)
	_emit_multimeshes(parent, rock_variants, rock_xforms, 150.0)
	_emit_multimeshes(parent, bush_variants, bush_xforms, 130.0)


static func _new_xform_buckets(count: int) -> Array:
	var buckets := []
	for i in count:
		buckets.append([])
	return buckets


static func _place_xform(pos: Vector3, yaw: float, s: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), pos)


## Builds one MultiMeshInstance3D per non-empty variant bucket.
static func _emit_multimeshes(parent: Node3D, variants: Array, xforms: Array, vis_range: float) -> void:
	for i in variants.size():
		var mesh: ArrayMesh = variants[i]
		var list: Array = xforms[i]
		if mesh == null or list.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = list.size()
		var minp := Vector3.INF
		var maxp := -Vector3.INF
		for j in list.size():
			var t: Transform3D = list[j]
			mm.set_instance_transform(j, t)
			minp.x = minf(minp.x, t.origin.x); minp.y = minf(minp.y, t.origin.y); minp.z = minf(minp.z, t.origin.z)
			maxp.x = maxf(maxp.x, t.origin.x); maxp.y = maxf(maxp.y, t.origin.y); maxp.z = maxf(maxp.z, t.origin.z)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		var margin := 6.0
		mmi.custom_aabb = AABB(minp - Vector3.ONE * margin, (maxp - minp) + Vector3.ONE * margin * 2.0)
		mmi.visibility_range_end = vis_range
		parent.add_child(mmi)


# --------------------------------------------------- unit mesh construction ---
# Every instance of a given tree/rock/bush variant shares one merged mesh
# (all sub-meshes baked into a single ArrayMesh, one surface per material) so
# it can be driven by a MultiMesh. Built once per variant and cached.

const TREE_NOMINAL_HEIGHT := 5.0
const ROCK_NOMINAL_HEIGHT := 0.9
const BUSH_NOMINAL_HEIGHT := 0.85


static func _tree_variant_meshes() -> Array:
	return _variant_meshes("tree", TREE_MODEL_PATHS, [ProcMat.bark(), ProcMat.foliage()], TREE_NOMINAL_HEIGHT, _unit_primitive_tree_mesh)


static func _rock_variant_meshes() -> Array:
	return _variant_meshes("rock", ROCK_MODEL_PATHS, [ProcMat.dark_stone()], ROCK_NOMINAL_HEIGHT, _unit_primitive_rock_mesh)


static func _bush_variant_meshes() -> Array:
	return _variant_meshes("bush", BUSH_MODEL_PATHS, [ProcMat.foliage()], BUSH_NOMINAL_HEIGHT, _unit_primitive_bush_meshes)


## Shared cache lookup: real drop-in models when present, else a primitive
## fallback (possibly several variants, for visual variety without models).
static func _variant_meshes(kind: String, model_paths: Array, palette: Array, nominal_height: float, fallback: Callable) -> Array:
	var cache_key := "%s_variants" % kind
	if _unit_mesh_cache.has(cache_key):
		return _unit_mesh_cache[cache_key]
	var variants := []
	for path in model_paths:
		var m := _unit_model_mesh(path, palette, nominal_height)
		if m != null:
			variants.append(m)
	if variants.is_empty():
		variants = fallback.call()
	_unit_mesh_cache[cache_key] = variants
	return variants


static func _unit_model_mesh(path: String, palette: Array, nominal_height: float) -> ArrayMesh:
	var cache_key := "%s|%.3f" % [path, nominal_height]
	if _unit_mesh_cache.has(cache_key):
		return _unit_mesh_cache[cache_key]
	var scene := _load_recolored_model(path, palette)
	if scene == null:
		_unit_mesh_cache[cache_key] = null
		return null
	var inst := scene.instantiate()
	var mesh := _build_unit_mesh(inst, nominal_height)
	inst.free()
	_unit_mesh_cache[cache_key] = mesh
	return mesh


## Merges every MeshInstance3D under `root` into one ArrayMesh (grouped by
## material into surfaces), uniformly rescaled about `root`'s origin so its
## overall height matches `nominal_height`.
static func _build_unit_mesh(root: Node3D, nominal_height: float) -> ArrayMesh:
	var aabb := AABB()
	var first := true
	var mesh_instances := root.find_children("*", "MeshInstance3D", true, false)
	for mi in mesh_instances:
		var b: AABB = (mi as MeshInstance3D).get_aabb()
		aabb = b if first else aabb.merge(b)
		first = false
	var native_height := maxf(aabb.size.y, 0.01)
	var scale_xform := Transform3D(Basis().scaled(Vector3.ONE * (nominal_height / native_height)), Vector3.ZERO)

	var parts := []
	for mi in mesh_instances:
		var mi3 := mi as MeshInstance3D
		var mesh: Mesh = mi3.mesh
		if mesh == null:
			continue
		var rel := _transform_relative_to(mi3, root)
		for s in mesh.get_surface_count():
			parts.append({"mesh": mesh, "surface": s, "xform": scale_xform * rel, "material": mi3.get_active_material(s)})
	return _merge_parts(parts)


static func _transform_relative_to(node: Node3D, ancestor: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n := node
	while n != null and n != ancestor:
		t = n.transform * t
		n = n.get_parent() as Node3D
	return t


## Flattens tagged mesh parts into one ArrayMesh, one surface per distinct
## material (SurfaceTool.append_from bakes each part's transform into its
## vertices, so all instances of the merged mesh render correctly with a
## single shared material per surface).
static func _merge_parts(parts: Array) -> ArrayMesh:
	var groups := {}
	var order := []
	for part in parts:
		var mat: Material = part.material
		var key := mat.get_instance_id() if mat != null else 0
		if not groups.has(key):
			groups[key] = {"material": mat, "items": []}
			order.append(key)
		groups[key].items.append(part)
	var result := ArrayMesh.new()
	for key in order:
		var group: Dictionary = groups[key]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for part in group.items:
			st.append_from(part.mesh, part.surface, part.xform)
		st.index()
		st.commit(result)
		if group.material != null:
			result.surface_set_material(result.get_surface_count() - 1, group.material)
	return result


## Primitive fallbacks (used only when the matching GLB assets are missing)
## built once at s=1 and merged the same way real models are.
static func _unit_primitive_tree_mesh() -> Array:
	var root := Node3D.new()
	var trunk := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.14
	cyl.bottom_radius = 0.22
	cyl.height = 2.6
	trunk.mesh = cyl
	trunk.position.y = 1.3
	trunk.material_override = ProcMat.bark()
	root.add_child(trunk)
	for i in 3:
		var cone := MeshInstance3D.new()
		var cmesh := CylinderMesh.new()
		cmesh.top_radius = 0.01
		cmesh.bottom_radius = 1.5 - i * 0.42
		cmesh.height = 2.1
		cone.mesh = cmesh
		cone.position.y = 2.4 + i * 1.35
		cone.material_override = ProcMat.foliage()
		root.add_child(cone)
	var mesh := _build_unit_mesh(root, TREE_NOMINAL_HEIGHT)
	root.free()
	return [mesh]


static func _unit_primitive_rock_mesh() -> Array:
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.5
	sph.height = 0.7
	mi.mesh = sph
	mi.position = Vector3(0, 0.15, 0)
	mi.material_override = ProcMat.dark_stone()
	root.add_child(mi)
	var mesh := _build_unit_mesh(root, ROCK_NOMINAL_HEIGHT)
	root.free()
	return [mesh]


static func _unit_primitive_bush_meshes() -> Array:
	var meshes := []
	for variant_seed in [101, 202, 303]:
		var rng := RandomNumberGenerator.new()
		rng.seed = variant_seed
		var root := Node3D.new()
		var clusters := 3 + (1 if rng.randf() < 0.5 else 0)
		for i in clusters:
			var mi := MeshInstance3D.new()
			var sph := SphereMesh.new()
			var r := 0.32 + rng.randf() * 0.22
			sph.radius = r
			sph.height = r * 1.7
			mi.mesh = sph
			var ang := TAU * float(i) / float(clusters) + rng.randf() * 0.6
			mi.position = Vector3(cos(ang) * 0.22, r * 0.6, sin(ang) * 0.22)
			mi.material_override = ProcMat.foliage()
			root.add_child(mi)
		meshes.append(_build_unit_mesh(root, BUSH_NOMINAL_HEIGHT))
		root.free()
	return meshes


const TREE_MODEL_PATHS := [
	"res://assets/models/tree_pine_a.glb",
	"res://assets/models/tree_pine_b.glb",
	"res://assets/models/tree_broadleaf_a.glb",
	"res://assets/models/tree_broadleaf_b.glb",
]
const ROCK_MODEL_PATHS := [
	"res://assets/models/rock_a.glb",
	"res://assets/models/rock_b.glb",
]
const BUSH_MODEL_PATHS := [
	"res://assets/models/bush_a.glb",
	"res://assets/models/bush_b.glb",
]


static func tree(parent: Node3D, pos: Vector3, s := 1.0) -> Node3D:
	var yaw := pos.x * 13.7 + pos.z * 7.3
	var idx := int(absf(pos.x * 12.9 + pos.z * 3.7)) % TREE_MODEL_PATHS.size()
	var model := _load_recolored_model(TREE_MODEL_PATHS[idx], [ProcMat.bark(), ProcMat.foliage()])
	if model != null:
		return _place_model(parent, model, pos, 5.0 * s, yaw)

	var t := Node3D.new()
	parent.add_child(t)
	t.position = pos
	t.rotation_degrees.y = yaw

	var trunk := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.14 * s
	cyl.bottom_radius = 0.22 * s
	cyl.height = 2.6 * s
	trunk.mesh = cyl
	trunk.position.y = 1.3 * s
	trunk.material_override = ProcMat.bark()
	t.add_child(trunk)

	for i in 3:
		var cone := MeshInstance3D.new()
		var cmesh := CylinderMesh.new()
		cmesh.top_radius = 0.01
		cmesh.bottom_radius = (1.5 - i * 0.42) * s
		cmesh.height = 2.1 * s
		cone.mesh = cmesh
		cone.position.y = (2.4 + i * 1.35) * s
		cone.material_override = ProcMat.foliage()
		cone.visibility_range_end = 190.0
		t.add_child(cone)
	return t


static func rock(parent: Node3D, pos: Vector3, s := 1.0) -> void:
	var idx := int(absf(pos.x * 9.1 + pos.z * 5.3)) % ROCK_MODEL_PATHS.size()
	var model := _load_recolored_model(ROCK_MODEL_PATHS[idx], [ProcMat.dark_stone()])
	if model != null:
		_place_model(parent, model, pos, 0.9 * s, randf() * 360.0)
		return

	var mi := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.5 * s
	sph.height = 0.7 * s
	mi.mesh = sph
	mi.position = pos + Vector3(0, 0.15 * s, 0)
	mi.rotation_degrees = Vector3(randf() * 40.0, randf() * 360.0, 0)
	mi.material_override = ProcMat.dark_stone()
	mi.visibility_range_end = 150.0
	parent.add_child(mi)


## A low undergrowth clump — several overlapping foliage puffs at ground
## level, breaking up bare dirt between the trees.
static func bush(parent: Node3D, pos: Vector3, s := 1.0) -> Node3D:
	var idx := int(absf(pos.x * 7.7 + pos.z * 4.1)) % BUSH_MODEL_PATHS.size()
	var model := _load_recolored_model(BUSH_MODEL_PATHS[idx], [ProcMat.foliage()])
	if model != null:
		return _place_model(parent, model, pos, 0.85 * s, randf() * 360.0)

	var b := Node3D.new()
	parent.add_child(b)
	b.position = pos
	b.rotation_degrees.y = randf() * 360.0
	var clusters := 3 + (1 if randf() < 0.5 else 0)
	for i in clusters:
		var mi := MeshInstance3D.new()
		var sph := SphereMesh.new()
		var r := (0.32 + randf() * 0.22) * s
		sph.radius = r
		sph.height = r * 1.7
		mi.mesh = sph
		var ang := TAU * float(i) / float(clusters) + randf() * 0.6
		mi.position = Vector3(cos(ang) * 0.22 * s, r * 0.6, sin(ang) * 0.22 * s)
		mi.material_override = ProcMat.foliage()
		mi.visibility_range_end = 130.0
		b.add_child(mi)
	return b


# ------------------------------------------------------------ solid props ---

## A collidable box (floors, walls, ramps). Returns the StaticBody3D.
static func solid_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, yaw_deg := 0.0, pitch_deg := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees = Vector3(pitch_deg, yaw_deg, 0)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	body.add_child(mi)
	parent.add_child(body)
	return body


## A decorative, non-collidable box.
static func box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, yaw_deg := 0.0) -> MeshInstance3D:
	var key := "box_%s_%s" % [str(size.snapped(Vector3(0.001, 0.001, 0.001))), mat.get_instance_id()]
	var mesh: BoxMesh = _mesh_cache.get_or_add(key, BoxMesh.new())
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees.y = yaw_deg
	mi.material_override = mat
	parent.add_child(mi)
	return mi


## Wrecked car shell for the crash aftermath.
static func wrecked_car(parent: Node3D, pos: Vector3, yaw_deg := 0.0) -> Node3D:
	var car := Node3D.new()
	parent.add_child(car)
	car.position = pos
	car.rotation_degrees.y = yaw_deg

	var body_mat := ProcMat.rust()
	solid_box(car, Vector3(0, 0.55, 0), Vector3(4.2, 1.0, 1.9), body_mat)
	solid_box(car, Vector3(-0.2, 1.35, 0), Vector3(2.2, 0.85, 1.75), body_mat, 0.0, 8.0)
	box(car, Vector3(1.9, 1.0, 0.6), Vector3(0.9, 0.06, 1.1), body_mat, 18.0) # popped hood
	for wx in [-1.4, 1.4]:
		for wz in [-0.95, 0.95]:
			var wheel := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.34
			cyl.bottom_radius = 0.34
			cyl.height = 0.24
			wheel.mesh = cyl
			wheel.position = Vector3(wx, 0.32 if absf(wz) < 1 else 0.32, wz)
			wheel.rotation_degrees = Vector3(0, 0, 90)
			wheel.material_override = ProcMat.flat(Color(0.04, 0.04, 0.045))
			car.add_child(wheel)
	particles(car, Vector3(0, 1.6, -0.4), Vector3(0.8, 1.0, 1.4), Color(0.25, 0.25, 0.27, 0.4), 26, 0.35, 0.35)
	return car


## Wooden signpost with readable Label3D text.
static func sign_post(parent: Node3D, pos: Vector3, yaw_deg: float, text: String) -> Node3D:
	var post := Node3D.new()
	parent.add_child(post)
	post.position = pos
	post.rotation_degrees.y = yaw_deg
	box(post, Vector3(0, 1.0, 0), Vector3(0.12, 2.0, 0.12), ProcMat.wood())
	var panel := box(post, Vector3(0, 1.7, 0.07), Vector3(1.7, 0.5, 0.06), ProcMat.wood())
	panel.visibility_range_end = 60.0
	var label := Label3D.new()
	label.text = text
	label.font_size = 84
	label.pixel_size = 0.004
	label.modulate = Color(0.92, 0.88, 0.78)
	label.outline_size = 14
	label.position = Vector3(0, 1.7, 0.105)
	post.add_child(label)
	return post


## Billboarded particle field: dust motes, fireflies, snowfall, smoke.
static func particles(parent: Node3D, center: Vector3, extents: Vector3, color: Color,
		amount := 60, size := 0.05, speed := 0.25, drift_down := false) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = maxi(4, int(round(amount * Graphics.density_scale())))
	p.lifetime = maxf(extents.length() / maxf(speed, 0.05), 3.0)
	p.preprocess = 2.0
	p.visibility_aabb = AABB(-extents * 2.0, extents * 4.0)

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents
	pm.direction = Vector3(0, -1 if drift_down else 0.2, 0)
	pm.spread = 180.0 if not drift_down else 25.0
	pm.gravity = Vector3.ZERO
	pm.initial_velocity_min = speed
	pm.initial_velocity_max = speed * 2.0
	pm.scale_min = 0.5
	pm.scale_max = 1.4
	p.process_material = pm

	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.albedo_color = color
	quad.material = dm
	p.draw_pass_1 = quad

	p.position = center
	p.emitting = true
	parent.add_child(p)
	return p
