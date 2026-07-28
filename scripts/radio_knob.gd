class_name RadioKnob
extends Control

signal value_changed(value: float)

@export var min_value: float = 0.0
@export var max_value: float = 100.0
@export var start_angle_deg: float = -135.0
@export var end_angle_deg: float = 135.0

var value: float = 0.0

var _dragging: bool = false

func set_value(new_value: float) -> void:
	value = clampf(new_value, min_value, max_value)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		if event.pressed:
			_apply_mouse_position(event.position)
	elif event is InputEventMouseMotion and _dragging:
		_apply_mouse_position(event.position)

func _apply_mouse_position(local_pos: Vector2) -> void:
	var angle_deg: float = clampf(_angle_from_center(local_pos), start_angle_deg, end_angle_deg)
	var t: float = (angle_deg - start_angle_deg) / (end_angle_deg - start_angle_deg)
	set_value(min_value + t * (max_value - min_value))
	value_changed.emit(value)

func _angle_from_center(local_pos: Vector2) -> float:
	var center: Vector2 = size / 2.0
	var dir: Vector2 = local_pos - center
	return rad_to_deg(atan2(dir.x, -dir.y))

func _draw() -> void:
	var center: Vector2 = size / 2.0
	var radius: float = minf(size.x, size.y) / 2.0 - 4.0
	draw_circle(center, radius, Color(0.04, 0.22, 0.26, 0.95))
	draw_arc(center, radius, 0.0, TAU, 64, Color(0.25, 0.95, 1.0, 1.0), 3.0, true)
	var t: float = (value - min_value) / (max_value - min_value)
	var angle_deg: float = start_angle_deg + t * (end_angle_deg - start_angle_deg)
	var angle_rad: float = deg_to_rad(angle_deg)
	var dir: Vector2 = Vector2(sin(angle_rad), -cos(angle_rad))
	draw_line(center, center + dir * (radius - 6.0), Color(1.0, 0.75, 0.15, 1.0), 5.0, true)
	draw_circle(center, 7.0, Color(1.0, 0.75, 0.15, 1.0))
