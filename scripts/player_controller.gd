extends CharacterBody3D

const PlanetMotion = preload("res://scripts/planet_motion.gd")

@export var move_speed: float = 4.5
@export var mouse_sensitivity: float = 0.0025
@export var pitch_limit_degrees: float = 85.0
@export var planet_gravity: float = 12.0
@export var jump_velocity: float = 5.5
@export var jump_hold_acceleration: float = 14.0
@export var jump_hold_time: float = 0.22

@onready var camera: Camera3D = $Camera3D
@onready var body_anim_player: AnimationPlayer = $Body/AnimationPlayer
@onready var body_head: MeshInstance3D = $Body/CharacterArmature/Skeleton3D/SpaceSuit_Head

var pitch: float = 0.0
var input_enabled: bool = true

var on_planet: bool = false
var planet_center: Vector3 = Vector3.ZERO
var planet_radius: float = 0.0
var _jump_elapsed: float = 0.0
var _jump_started: bool = false

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if body_head:
		body_head.visible = false
	if body_anim_player:
		for anim_name in ["Idle", "Walk"]:
			var anim := body_anim_player.get_animation(anim_name)
			if anim:
				anim.loop_mode = Animation.LOOP_LINEAR
		body_anim_player.play("Idle")

func enter_planet_mode(center: Vector3, radius: float) -> void:
	on_planet = true
	planet_center = center
	planet_radius = radius

func exit_planet_mode() -> void:
	on_planet = false
	var current_yaw: float = global_transform.basis.get_euler().y
	global_transform.basis = Basis(Vector3.UP, current_yaw)
	pitch = 0.0
	camera.rotation.x = 0.0
	up_direction = Vector3.UP

func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if event is InputEventMouseMotion:
		if on_planet:
			rotate_object_local(Vector3.UP, -event.relative.x * mouse_sensitivity)
		else:
			rotate_y(-event.relative.x * mouse_sensitivity)
		pitch = clamp_pitch(pitch, -event.relative.y * mouse_sensitivity, deg_to_rad(pitch_limit_degrees))
		camera.rotation.x = pitch

static func clamp_pitch(current: float, delta: float, limit: float) -> float:
	return clamp(current + delta, -limit, limit)

static func can_start_jump(is_grounded: bool, just_pressed: bool) -> bool:
	return is_grounded and just_pressed

static func should_keep_jump_active(
		input_is_enabled: bool, started_this_frame: bool, boost_remaining: bool) -> bool:
	return input_is_enabled and (started_this_frame or boost_remaining)

func _physics_process(delta: float) -> void:
	if on_planet:
		_physics_process_planet(delta)
	else:
		_physics_process_flat()
	_update_body_animation()

func _physics_process_flat() -> void:
	if not input_enabled:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return
	var input_dir := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	)
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	velocity.x = direction.x * move_speed
	velocity.z = direction.z * move_speed
	move_and_slide()

func _physics_process_planet(delta: float) -> void:
	var minimum_radius := planet_radius + 0.9
	if global_position.distance_to(planet_center) < minimum_radius:
		global_position = PlanetMotion.corrected_surface_position(
			global_position, planet_center, minimum_radius)
	var up := PlanetMotion.radial_up(global_position, planet_center)
	_align_to_planet_surface(up)
	up_direction = up
	var radial_velocity := velocity.project(up_direction)
	if not input_enabled:
		_jump_started = should_keep_jump_active(input_enabled, false, false)
		velocity = radial_velocity - up_direction * planet_gravity * delta
		move_and_slide()
		return
	var input_dir := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	)
	var move_dir := PlanetMotion.tangent_direction(global_transform.basis, input_dir, up_direction)
	velocity = move_dir * move_speed + radial_velocity
	var grounded := is_on_floor()
	var jump_started_now := can_start_jump(grounded, Input.is_action_just_pressed("jump"))
	if jump_started_now:
		velocity += up_direction * jump_velocity
		_jump_elapsed = 0.0
		_jump_started = true
	var boost_remaining := PlanetMotion.jump_boost_remaining(
			grounded, _jump_started, Input.is_action_pressed("jump"),
			_jump_elapsed, jump_hold_time)
	if boost_remaining:
		velocity += up_direction * jump_hold_acceleration * delta
		_jump_elapsed += delta
	_jump_started = should_keep_jump_active(input_enabled, jump_started_now, boost_remaining)
	velocity += -up_direction * planet_gravity * delta
	move_and_slide()

func _align_to_planet_surface(up: Vector3) -> void:
	var old_up: Vector3 = global_transform.basis.y
	var axis: Vector3 = old_up.cross(up)
	if axis.length() > 0.0001:
		var angle: float = old_up.angle_to(up)
		global_transform.basis = Basis(axis.normalized(), angle) * global_transform.basis
	global_transform.basis = global_transform.basis.orthonormalized()

func _update_body_animation() -> void:
	if not body_anim_player:
		return
	var horizontal_speed: float
	if on_planet:
		horizontal_speed = (velocity - velocity.project(up_direction)).length()
	else:
		horizontal_speed = Vector2(velocity.x, velocity.z).length()
	var is_moving := horizontal_speed > 0.1
	var target_anim := "Walk" if is_moving else "Idle"
	if body_anim_player.current_animation != target_anim:
		body_anim_player.play(target_anim)
