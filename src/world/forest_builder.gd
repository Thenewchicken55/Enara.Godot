class_name ForestBuilder
## Static helpers that assemble Enara's 3D worlds from primitives at runtime.
##
## The art direction is "silhouettes in fog": near-black geometry, heavy
## atmospheric fog, and a handful of motivated lights. See docs/ARCHITECTURE.md.

static var _mesh_cache := {}


# ----------------------------------------------------------- environment ---

## Night atmosphere: dark sky, fog, subtle glow for the emissive props.
static func night_environment(parent: Node3D, fog_density := 0.035, ambient_energy := 0.2) -> WorldEnvironment:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.015, 0.03)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.42, 0.6)
	env.ambient_light_energy = ambient_energy
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.065, 0.11)
	env.fog_density = fog_density
	env.fog_sky_affect = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.1
	we.environment = env
	parent.add_child(we)
	return we


## Cold moonlight with shadows.
static func moonlight(parent: Node3D, energy := 0.25) -> DirectionalLight3D:
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(0.55, 0.65, 0.95)
	sun.light_energy = energy
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-38, 145, 0)
	parent.add_child(sun)
	return sun


# ---------------------------------------------------------------- terrain ---

static func ground(parent: Node3D, size := Vector2(700, 700), color: Color = Color(0.045, 0.055, 0.04)) -> StaticBody3D:
	return solid_box(parent, Vector3(0, -0.4, 0), Vector3(size.x, 0.8, size.y), ProcMat.flat(color))


static func road(parent: Node3D, length := 400.0, width := 7.0) -> MeshInstance3D:
	return box(parent, Vector3(0, 0.02, -length * 0.5 + 30), Vector3(width, 0.08, length), ProcMat.asphalt())


static func trail(parent: Node3D, length := 380.0, width := 2.6) -> MeshInstance3D:
	return box(parent, Vector3(0, 0.015, -length * 0.5 + 10), Vector3(width, 0.06, length), ProcMat.dirt_trail())


# ------------------------------------------------------------------ flora ---

static func scatter_trees(parent: Node3D, length := 300.0, corridor := 8.0, spacing := 2.4, seed_value := 1234) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for z in range(20, -int(length) - 40, -int(spacing)):
		for side in [-1.0, 1.0]:
			# Density falls off away from the path; keep a clear corridor.
			if rng.randf() > 0.72:
				continue
			var dist := corridor + pow(rng.randf(), 1.7) * 46.0
			var x := side * dist
			var jitter_z := rng.randf_range(-spacing, spacing)
			tree(parent, Vector3(x, 0.0, float(z) + jitter_z), rng.randf_range(0.8, 1.9))


static func tree(parent: Node3D, pos: Vector3, s := 1.0) -> Node3D:
	var t := Node3D.new()
	parent.add_child(t)
	t.position = pos
	t.rotation_degrees.y = pos.x * 13.7 + pos.z * 7.3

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
	var mi := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.5 * s
	sph.height = 0.7 * s
	mi.mesh = sph
	mi.position = pos
	mi.rotation_degrees = Vector3(randf() * 40.0, randf() * 360.0, 0)
	mi.material_override = ProcMat.dark_stone()
	parent.add_child(mi)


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
	p.amount = amount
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
