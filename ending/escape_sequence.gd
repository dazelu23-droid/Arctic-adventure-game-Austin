extends Node

signal escape_succeeded
signal escape_failed

@export var time_limit: float = 75.0

var time_remaining: float = 0.0
var active: bool = false

func start() -> void:
	time_remaining = time_limit
	active = true

func is_active() -> bool:
	return active

func tick(delta: float) -> void:
	if not active:
		return
	time_remaining -= delta
	if time_remaining <= 0.0:
		time_remaining = 0.0
		active = false
		escape_failed.emit()

func player_reached_vehicle() -> void:
	if not active:
		return
	active = false
	escape_succeeded.emit()
