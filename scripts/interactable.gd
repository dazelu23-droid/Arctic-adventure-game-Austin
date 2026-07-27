extends Area3D

signal interacted

@export var prompt_text: String = "Talk"

var player_in_range: bool = false

@onready var prompt: Node = get_node_or_null("../InteractPrompt")

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_update_prompt_visibility()

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		set_player_in_range(true)

func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		set_player_in_range(false)

func set_player_in_range(value: bool) -> void:
	player_in_range = value
	_update_prompt_visibility()

func _update_prompt_visibility() -> void:
	if prompt:
		prompt.visible = player_in_range

func _unhandled_input(event: InputEvent) -> void:
	if player_in_range and event.is_action_pressed("interact"):
		interacted.emit()
