extends CharacterBody3D

@export var move_speed: float = 4.5
@export var mouse_sensitivity: float = 0.0025
@export var pitch_limit_degrees: float = 85.0

@onready var camera: Camera3D = $Camera3D

var pitch: float = 0.0
var input_enabled: bool = true

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * mouse_sensitivity)
		pitch = clamp_pitch(pitch, -event.relative.y * mouse_sensitivity, deg_to_rad(pitch_limit_degrees))
		camera.rotation.x = pitch

static func clamp_pitch(current: float, delta: float, limit: float) -> float:
	return clamp(current + delta, -limit, limit)

func _physics_process(_delta: float) -> void:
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
