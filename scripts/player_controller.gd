extends CharacterBody3D

@export var move_speed: float = 4.5
@export var mouse_sensitivity: float = 0.0025
@export var pitch_limit_degrees: float = 85.0

@onready var camera: Camera3D = $Camera3D
@onready var body_anim_player: AnimationPlayer = $Body/AnimationPlayer
@onready var body_head: MeshInstance3D = $Body/CharacterArmature/Skeleton3D/SpaceSuit_Head

var pitch: float = 0.0
var input_enabled: bool = true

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
		_update_body_animation()
		return
	var input_dir := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	)
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	velocity.x = direction.x * move_speed
	velocity.z = direction.z * move_speed
	move_and_slide()
	_update_body_animation()

func _update_body_animation() -> void:
	if not body_anim_player:
		return
	var is_moving := Vector2(velocity.x, velocity.z).length() > 0.1
	var target_anim := "Walk" if is_moving else "Idle"
	if body_anim_player.current_animation != target_anim:
		body_anim_player.play(target_anim)
