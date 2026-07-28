extends Node

@export var fragment_id: String
@export var puzzle_logic_path: NodePath

var state_override: Object

func _ready() -> void:
	var puzzle := get_node(puzzle_logic_path)
	puzzle.solved.connect(_on_solved)

func _on_solved() -> void:
	var state: Object = state_override if state_override != null else GameState
	state.add_fragment(fragment_id)
