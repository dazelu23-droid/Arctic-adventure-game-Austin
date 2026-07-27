extends Node3D

@onready var archive_door: Node3D = $ArchiveLock

func _ready() -> void:
	GameState.flag_changed.connect(_on_flag_changed)
	_apply_archive_lock_state(GameState.get_flag("archive_unlocked"))

func _on_flag_changed(flag_name: String, value: bool) -> void:
	if flag_name == "archive_unlocked":
		_apply_archive_lock_state(value)

func _apply_archive_lock_state(unlocked: bool) -> void:
	if archive_door.has_node("DoorMesh"):
		archive_door.get_node("DoorMesh").visible = not unlocked
	if archive_door.has_node("DoorCollision"):
		archive_door.get_node("DoorCollision").disabled = unlocked
