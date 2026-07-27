extends Node3D

const EscapeSequenceScript = preload("res://ending/escape_sequence.gd")

@onready var archive_door: Node3D = $ArchiveLock
@onready var escape_sequence: Node = EscapeSequenceScript.new()
@onready var snow_vehicle: Node3D = $ExteriorYard/SnowVehicle
@onready var vehicle_trigger: Area3D = $ExteriorYard/SnowVehicle/VehicleTrigger
@onready var player: CharacterBody3D = $Player

var escape_started: bool = false

func _ready() -> void:
	add_child(escape_sequence)
	escape_sequence.time_limit = 75.0
	escape_sequence.escape_succeeded.connect(_on_escape_succeeded)
	escape_sequence.escape_failed.connect(_on_escape_failed)
	vehicle_trigger.body_entered.connect(_on_vehicle_trigger_body_entered)
	GameState.flag_changed.connect(_on_flag_changed)
	_apply_archive_lock_state(GameState.get_flag("archive_unlocked"))

func _process(delta: float) -> void:
	escape_sequence.tick(delta)

func _on_flag_changed(flag_name: String, value: bool) -> void:
	if flag_name == "archive_unlocked":
		_apply_archive_lock_state(value)
	elif flag_name == "signal_decoded" and value and not escape_started:
		_start_ending()

func _apply_archive_lock_state(unlocked: bool) -> void:
	if archive_door.has_node("DoorMesh"):
		archive_door.get_node("DoorMesh").visible = not unlocked
	if archive_door.has_node("DoorCollision"):
		archive_door.get_node("DoorCollision").disabled = unlocked

func _start_ending() -> void:
	escape_started = true
	_play_reveal_cues()
	escape_sequence.start()

func _play_reveal_cues() -> void:
	var lights := get_tree().get_nodes_in_group("flicker_lights")
	for light in lights:
		var tween := create_tween()
		tween.set_loops(4)
		tween.tween_property(light, "light_energy", 0.1, 0.15)
		tween.tween_property(light, "light_energy", 1.0, 0.15)
	if archive_door.has_node("RevealRumble"):
		archive_door.get_node("RevealRumble").play()

func _on_vehicle_trigger_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") and escape_sequence.is_active():
		escape_sequence.player_reached_vehicle()

func _on_escape_succeeded() -> void:
	get_tree().paused = true
	print("You made it. Roll credits.")

func _on_escape_failed() -> void:
	player.global_position = archive_door.global_position
	escape_sequence.start()
