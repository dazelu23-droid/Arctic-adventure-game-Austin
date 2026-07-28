class_name Oscilloscope
extends Control

@export var closeness: float = 0.0

var _time: float = 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	set_process(true)

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 0.0 or h <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.06, 0.05, 1.0))
	var mid: float = h / 2.0
	var sample_count: int = 96
	var points := PackedVector2Array()
	points.resize(sample_count)
	var noise_amp: float = (1.0 - closeness) * h * 0.4
	for i in range(sample_count):
		var x: float = w * i / float(sample_count - 1)
		var t: float = _time * 3.0 + i * 0.2
		var clean_wave: float = sin(t) * (h * 0.32)
		var noise: float = _rng.randf_range(-1.0, 1.0) * noise_amp
		var y: float = mid - lerpf(clean_wave * 0.4, clean_wave, closeness) - noise
		points[i] = Vector2(x, y)
	var trace_color: Color = Color(0.3, 1.0, 0.5, 1.0).lerp(Color(1.0, 0.3, 0.3, 1.0), 1.0 - closeness)
	draw_polyline(points, trace_color, 2.0, true)
	draw_line(Vector2(0, mid), Vector2(w, mid), Color(0.2, 0.5, 0.4, 0.4), 1.0)
