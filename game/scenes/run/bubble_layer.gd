class_name BubbleLayer
extends Node2D
## Placeholder bubbles: a filled ring at each bubble of the stream, shifted by the run's scroll.

@export var fill_color: Color = Color.WHITE
@export var ring_color: Color = Color.WHITE
@export var ring_width: float = 1.5
@export var ring_points: int = 16

var _stream: BubbleStream
var _scroll: float = 0.0
var _blend: float = 1.0


## `blend` is how far between the last two steps the picture is (0 .. 1), as for Puff.
func show_stream(stream: BubbleStream, scroll: float, blend: float) -> void:
	_stream = stream
	_scroll = scroll
	_blend = blend
	queue_redraw()


func _draw() -> void:
	if _stream == null:
		return
	var shift := Vector2(-_scroll, 0.0)
	for i: int in _stream.positions.size():
		var at: Vector2 = _stream.previous[i].lerp(_stream.positions[i], _blend) + shift
		var r: float = _stream.radii[i]
		draw_circle(at, r, fill_color)
		draw_arc(at, r, 0.0, TAU, ring_points, ring_color, ring_width)
