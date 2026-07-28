extends Node3D

@onready var interaction_area: Area3D = $InteractionArea
@onready var tuning_layer: CanvasLayer = $TuningLayer
@onready var puzzle_logic: Node = $PuzzleLogic
@onready var static_noise: AudioStreamPlayer3D = $StaticNoise
@onready var oscilloscope: Oscilloscope = $TuningLayer/Panel/Oscilloscope

func _ready() -> void:
	interaction_area.interacted.connect(_on_interacted)
	puzzle_logic.solved.connect(_on_solved)

func _on_interacted() -> void:
	PuzzleUI.set_open(tuning_layer, not tuning_layer.visible, get_tree())

func _on_solved() -> void:
	PuzzleUI.set_open(tuning_layer, false, get_tree())

func _on_frequency_changed(value: float) -> void:
	puzzle_logic.set_frequency(value)
	var distance: float = abs(puzzle_logic.current_frequency - puzzle_logic.target_frequency)
	var closeness: float = clamp(1.0 - (distance / 50.0), 0.0, 1.0)
	static_noise.volume_db = lerp(-6.0, -40.0, closeness)
	static_noise.pitch_scale = lerp(1.6, 0.8, closeness)
	oscilloscope.closeness = closeness
