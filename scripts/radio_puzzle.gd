extends Node

signal solved

@export var target_frequency: float = 47.3
@export var tolerance: float = 1.5

var current_frequency: float = 0.0
var is_solved: bool = false

func set_frequency(value: float) -> void:
	current_frequency = clamp(value, 0.0, 100.0)

func is_locked_in() -> bool:
	return abs(current_frequency - target_frequency) <= tolerance

func lock_in() -> void:
	if is_solved:
		return
	if is_locked_in():
		is_solved = true
		GameState.set_flag("radio_tuned", true)
		solved.emit()
