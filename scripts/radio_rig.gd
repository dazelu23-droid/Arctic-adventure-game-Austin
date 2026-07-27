extends Node3D

@onready var interaction_area: Area3D = $InteractionArea
@onready var tuning_ui: Control = $TuningUI
@onready var puzzle_logic: Node = $PuzzleLogic
@onready var static_noise: AudioStreamPlayer3D = $StaticNoise

func _ready() -> void:
	interaction_area.interacted.connect(_on_interacted)

func _on_interacted() -> void:
	tuning_ui.visible = not tuning_ui.visible

func _on_frequency_changed(value: float) -> void:
	puzzle_logic.set_frequency(value)
	var distance: float = abs(puzzle_logic.current_frequency - puzzle_logic.target_frequency)
	var closeness: float = clamp(1.0 - (distance / 50.0), 0.0, 1.0)
	static_noise.volume_db = lerp(-6.0, -40.0, closeness)
	static_noise.pitch_scale = lerp(1.6, 0.8, closeness)
