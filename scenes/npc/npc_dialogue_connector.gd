extends Node3D

@onready var interaction_area: Area3D = $InteractionArea
@onready var dialogue_controller: Node = $DialogueController

func _ready() -> void:
	interaction_area.interacted.connect(_on_interacted)

func _on_interacted() -> void:
	var dialogue_box := get_tree().get_first_node_in_group("dialogue_box")
	if dialogue_box:
		dialogue_box.open_for(dialogue_controller)
