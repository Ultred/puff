class_name SeabedLayer
extends Node2D
## The rolling sea floor from the run's Seabed, drawn across the screen at the run's scroll.

@export var color: Color = Color.WHITE
@export var step_px: float = 16.0

var _seabed: Seabed
var _scroll: float = 0.0


func show_floor(seabed: Seabed, scroll: float) -> void:
	_seabed = seabed
	_scroll = scroll
	queue_redraw()


func _draw() -> void:
	if _seabed == null:
		return
	var view: Vector2 = get_viewport_rect().size
	var points := PackedVector2Array()
	var x: float = 0.0
	while x < view.x + step_px:
		points.append(Vector2(x, _seabed.at(_scroll + x)))
		x += step_px
	points.append(Vector2(x - step_px, view.y))
	points.append(Vector2(0.0, view.y))
	draw_colored_polygon(points, color)
