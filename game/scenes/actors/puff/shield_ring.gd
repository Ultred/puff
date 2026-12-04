class_name ShieldRing
extends Node2D
## The shield bubble around Puff: a ring that fades in and out with the shield instead of popping.

@export var color: Color = Color.WHITE

var _radius: float = 0.0
var _alpha: float = 0.0
var _width: float = 3.0
var _points: int = 32


func setup(cfg: Dictionary) -> void:
	_width = float(cfg["width"])
	_points = int(cfg["points"])


func show_ring(radius: float, alpha: float) -> void:
	if is_equal_approx(radius, _radius) and is_equal_approx(alpha, _alpha):
		return
	_radius = radius
	_alpha = alpha
	queue_redraw()


func _draw() -> void:
	if _alpha <= 0.01:
		return
	var shown := Color(color, color.a * _alpha)
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, _points, shown, _width, true)
