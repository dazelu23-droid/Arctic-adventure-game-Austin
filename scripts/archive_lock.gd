extends StaticBody3D

@onready var interaction_area: Area3D = $InteractionArea
@onready var keypad_ui: Control = $KeypadUI
@onready var puzzle_logic: Node = $PuzzleLogic
@onready var door_mesh: MeshInstance3D = $DoorMesh
@onready var door_collision: CollisionShape3D = $DoorCollision
@onready var code_input: LineEdit = $KeypadUI/CodeInput

func _ready() -> void:
	interaction_area.interacted.connect(_on_interacted)
	puzzle_logic.solved.connect(_on_solved)

func _on_interacted() -> void:
	keypad_ui.visible = not keypad_ui.visible

func _on_solved() -> void:
	door_mesh.visible = false
	door_collision.disabled = true
	keypad_ui.visible = false

func _on_enter_pressed() -> void:
	puzzle_logic.submit_code(code_input.text)
