extends Node3D

const SYMBOLS := ["L", "F", "Q", "Z", "N", "V", "J"]
const ALPHABET := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"

@onready var interaction_area: Area3D = $InteractionArea
@onready var decoder_layer: CanvasLayer = $DecoderLayer
@onready var puzzle_logic: Node = $PuzzleLogic
@onready var result_label: Label = $DecoderLayer/Panel/ResultLabel
@onready var picker_container: Control = $DecoderLayer/Panel/PickerContainer

var pickers: Dictionary = {}

func _ready() -> void:
	interaction_area.interacted.connect(_on_interacted)
	puzzle_logic.solved.connect(_on_solved)
	for symbol in SYMBOLS:
		var picker := picker_container.get_node(symbol + "Picker") as OptionButton
		for letter in ALPHABET:
			picker.add_item(letter)
		pickers[symbol] = picker

func _on_interacted() -> void:
	PuzzleUI.set_open(decoder_layer, not decoder_layer.visible, get_tree())

func _current_mapping() -> Dictionary:
	var mapping: Dictionary = {" ": " "}
	for symbol in SYMBOLS:
		var picker: OptionButton = pickers[symbol]
		mapping[symbol] = picker.get_item_text(picker.selected)
	return mapping

func _on_decode_pressed() -> void:
	puzzle_logic.submit(_current_mapping())

func _on_solved() -> void:
	result_label.text = puzzle_logic.decode(_current_mapping())
	result_label.visible = true
