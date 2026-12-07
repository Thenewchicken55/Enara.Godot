class_name FirstPersonPlayer
extends CharacterBody3D
## First-person controller: mouse look, injury limp (asymmetric gait, camera
## roll), head-bob footsteps, stumble effects, a glide mode for the Babel
## descent, and an interact ray for Interactable areas.

signal interacted(target: Node)

const GRAVITY := 12.0

var speed := 3.4
var frozen := false
var limp_amount := 0.0
var gliding := false

## External camera modifiers for cutscenes (hanging sway, crash tilt).
var cam_roll_offset := 0.0
var cam_pos_offset := Vector3.ZERO

var camera: Camera3D
var interact_target: Interactable = null

var _pitch := 0.0
var _bob_time := 0.0
var _last_step_phase := 0
var _shake := 0.0
var _stumble_time := 0.0
var _ray: RayCast3D
var _prompt: Label


func _ready() -> void:
	add_to_group("player")
	collision_layer = 1
	collision_mask = 1

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.7
	col.shape = cap
	col.position = Vector3(0, 0.85, 0)
	add_child(col)

	camera = Camera3D.new()
	camera.position = Vector3(0, 1.62, 0)
	camera.fov = GameState.settings.get("fov", 78.0)
	camera.current = true
	add_child(camera)

	_ray = RayCast3D.new()
	_ray.target_position = Vector3(0, 0, -2.6)
	_ray.collide_with_areas = true
	_ray.collide_with_bodies = false
	_ray.collision_mask = 4
	camera.add_child(_ray)

	_prompt = Label.new()
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_prompt.offset_top = 46.0
	_prompt.offset_bottom = 80.0
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_size_override("font_size", 21)
	_prompt.add_theme_color_override("font_color", Color(0.95, 0.9, 0.75))
	_prompt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_prompt.visible = false
	camera.add_child(_prompt)

	capture_mouse()


func capture_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func set_limp(amount: float) -> void:
	limp_amount = clampf(amount, 0.0, 1.0)


## Applies a field-of-view in degrees live to this player's camera. Called by
## the settings panels' FOV slider against whichever player instance is
## currently in the "player" group.
func set_fov(degrees: float) -> void:
	camera.fov = clampf(degrees, 65.0, 100.0)


## Forces the view pitch (cutscene framing); mouse look is ignored while frozen.
func set_pitch(degrees: float) -> void:
	_pitch = deg_to_rad(clampf(degrees, -85.0, 85.0))
	camera.rotation.x = _pitch


func shake(intensity := 1.0) -> void:
	_shake = maxf(_shake, intensity)


## Brief slowdown + camera jolt used when a QTE is missed.
func stumble() -> void:
	shake(1.1)
	_stumble_time = 0.9


func _unhandled_input(event: InputEvent) -> void:
	if frozen:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens := 0.0022 * float(GameState.settings.get("mouse_sensitivity", 1.0))
		rotate_y(-event.relative.x * sens)
		_pitch = clampf(_pitch - event.relative.y * sens, -1.4, 1.4)
		camera.rotation.x = _pitch
	elif event.is_action_pressed("interact") and interact_target != null:
		interacted.emit(interact_target)
		interact_target.run(self)


func _physics_process(delta: float) -> void:
	var wish := Vector3.ZERO
	if not frozen and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var iv := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		wish = transform.basis * Vector3(iv.x, 0, iv.y)
		wish.y = 0.0
		if wish.length() > 1.0:
			wish = wish.normalized()

	var spd := speed * (1.0 - 0.5 * limp_amount)
	if _stumble_time > 0.0:
		_stumble_time -= delta
		spd *= 0.45
	velocity.x = lerpf(velocity.x, wish.x * spd, minf(10.0 * delta, 1.0))
	velocity.z = lerpf(velocity.z, wish.z * spd, minf(10.0 * delta, 1.0))

	if gliding:
		velocity.y = maxf(velocity.y - 3.0 * delta, -2.4)
		if wish == Vector3.ZERO:
			var fwd := -transform.basis.z
			fwd.y = 0.0
			wish = fwd.normalized() * 0.8
	else:
		velocity.y -= GRAVITY * delta

	move_and_slide()

	if gliding and is_on_floor():
		gliding = false

	_update_camera(delta)
	_update_interact()


func _update_camera(delta: float) -> void:
	var hvel := Vector3(velocity.x, 0, velocity.z)
	var moving := hvel.length() > 0.4 and is_on_floor() and not frozen
	if moving:
		_bob_time += delta * (6.5 + 5.0 * limp_amount)
		var phase := int(_bob_time / PI)
		if phase != _last_step_phase:
			_last_step_phase = phase
			AudioManager.play_sfx("footstep", -16.0, randf_range(0.9, 1.15))

	var bob_y := sin(2.0 * _bob_time) * 0.02 - absf(sin(_bob_time)) * 0.075 * limp_amount
	var sway_x := cos(_bob_time * 0.5) * 0.055 * limp_amount
	var roll := sin(_bob_time) * 0.085 * limp_amount + cam_roll_offset

	var shake_vec := Vector3.ZERO
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 1.7)
		# "reduce_motion" tones the shake down rather than removing it, so a
		# stumble or shock still reads as physical feedback.
		var shake_scale := 0.35 if GameState.settings.get("reduce_motion", false) else 1.0
		shake_vec = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.06 * _shake * shake_scale
		roll += randf_range(-1, 1) * 0.04 * _shake * shake_scale

	camera.position = Vector3(0, 1.62, 0) + Vector3(sway_x, bob_y, 0) + cam_pos_offset + shake_vec
	camera.rotation.z = roll


func _update_interact() -> void:
	interact_target = null
	if not frozen and _ray.is_colliding():
		var c: Object = _ray.get_collider()
		if c is Interactable:
			interact_target = c as Interactable
	if interact_target != null:
		_prompt.text = "[E]  " + interact_target.prompt
		_prompt.visible = true
	else:
		_prompt.visible = false
