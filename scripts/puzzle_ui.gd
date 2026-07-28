class_name PuzzleUI
extends RefCounted

static func set_open(ui_layer: CanvasLayer, is_open: bool, tree: SceneTree) -> void:
	ui_layer.visible = is_open
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if is_open else Input.MOUSE_MODE_CAPTURED
	var player := tree.get_first_node_in_group("player")
	if player:
		player.input_enabled = not is_open
