class_name NPC
extends CharacterBody3D
## Minimal humanoid used for the old man, the woman of light, townsfolk,
## slaves, the doctor, and angelic figures.
##
## Movement is coroutine-friendly:
##   await npc.walk_to(point)
##   npc.follow(player)
##   await npc.walk_to(far_away, 6.0)  # flee

var walk_speed := 1.5
var follow_distance := 2.2

var _height := 1.7
var _robe_color := Color(0.1, 0.09, 0.12)
var _glow := false

var _follow_target: Node3D = null
var _walk_target := Vector3.ZERO
var _walking := false
var _bob_t := 0.0
var pivot: Node3D


func _init(npc_height := 1.7, robe_color := Color(0.1, 0.09, 0.12), glow := false) -> void:
	_height = npc_height
	_robe_color = robe_color
	_glow = glow


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = maxf(1.0, _height * 0.95)
	col.shape = cap
	col.position = Vector3(0, cap.height * 0.5, 0)
	add_child(col)

	pivot = Node3D.new()
	add_child(pivot)

	var robe_mat := ProcMat.holy_light() if _glow else ProcMat.robe(_robe_color)

	var body := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.17 * _height
	cyl.bottom_radius = 0.32 * _height
	cyl.height = _height * 0.62
	body.mesh = cyl
	body.position.y = _height * 0.31
	body.material_override = robe_mat
	pivot.add_child(body)

	var head := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.115 * _height
	sph.height = 0.23 * _height
	head.mesh = sph
	head.position.y = _height * 0.74
	head.material_override = robe_mat
	pivot.add_child(head)

	if _glow:
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.96, 0.85)
		light.light_energy = 4.0
		light.omni_range = 12.0
		light.position.y = _height * 0.8
		pivot.add_child(light)
		_halo_light = light
		_build_sun_halo(pivot, _height)


## A radiant halo sprite plus a pulsing rim light — sells "glowing like the sun".
var _halo_light: OmniLight3D
var _halo_sprite: MeshInstance3D
var _halo_t := 0.0

func _build_sun_halo(host: Node3D, npc_height: float) -> void:
	var halo := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(npc_height * 2.6, npc_height * 2.6)
	halo.mesh = quad
	halo.position.y = npc_height * 0.78

	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

void fragment() {
	vec2 c = UV - vec2(0.5);
	float r = length(c) * 2.0;
	float core = smoothstep(0.34, 0.0, r);
	float corona = pow(clamp(1.0 - r, 0.0, 1.0), 3.0);
	float rays = 0.0;
	float ang = atan(c.y, c.x);
	rays = pow(abs(sin(ang * 10.0 + TIME * 0.6)), 6.0) * smoothstep(1.0, 0.15, r);
	vec3 col = vec3(1.0, 0.96, 0.82) * (core * 1.6 + corona * 0.7 + rays * 0.5);
	ALBEDO = col;
	EMISSION = col * 3.0;
	ALPHA = clamp(core + corona * 0.8 + rays * 0.6, 0.0, 1.0);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	halo.material_override = mat
	host.add_child(halo)
	_halo_sprite = halo


func _physics_process(delta: float) -> void:
	var vel := Vector3.ZERO
	if _walking:
		var d := _walk_target - global_position
		d.y = 0.0
		if d.length() > 0.35:
			d = d.normalized()
			vel = d * walk_speed
			_face(d, delta)
		else:
			_walking = false
	elif _follow_target != null and is_instance_valid(_follow_target):
		var tp := _follow_target.global_position - global_position
		tp.y = 0.0
		if tp.length() > follow_distance:
			vel = tp.normalized() * walk_speed
			_face(tp.normalized(), delta)
	velocity = vel
	move_and_slide()
	_animate(delta, vel.length() > 0.15)
	if _glow:
		_animate_sun_halo(delta)


func _animate_sun_halo(delta: float) -> void:
	if _halo_sprite == null or not is_instance_valid(_halo_sprite):
		return
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		_halo_sprite.global_transform = _halo_sprite.global_transform.looking_at(
				_halo_sprite.global_position + (_halo_sprite.global_position - cam.global_position), Vector3.UP)
	_halo_t += delta
	if _halo_light != null and is_instance_valid(_halo_light):
		_halo_light.light_energy = 4.0 + sin(_halo_t * 1.6) * 0.7


func _face(dir: Vector3, delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), minf(8.0 * delta, 1.0))


func _animate(delta: float, moving: bool) -> void:
	if moving:
		_bob_t += delta * walk_speed * 3.2
		pivot.position.y = absf(sin(_bob_t)) * 0.05
		pivot.rotation.z = sin(_bob_t) * 0.03
	else:
		pivot.position.y = lerpf(pivot.position.y, 0.0, 8.0 * delta)
		pivot.rotation.z = lerpf(pivot.rotation.z, 0.0, 8.0 * delta)


## Walks toward a point; awaits until arrival (or `halt`).
func walk_to(point: Vector3, speed := -1.0) -> void:
	if speed > 0.0:
		walk_speed = speed
	_follow_target = null
	_walk_target = point
	_walking = true
	while _walking and is_inside_tree() and global_position.distance_to(point) > 0.5:
		await get_tree().physics_frame
	_walking = false


## Follows a node keeping roughly `dist` meters between us.
func follow(target: Node3D, dist := 2.2) -> void:
	follow_distance = dist
	_walk_target = global_position
	_follow_target = target


func halt() -> void:
	_walking = false
	_follow_target = null
