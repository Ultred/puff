class_name SharkView
extends HazardView
## Placeholder shark: a slate body with a fin, facing Puff; a "!" at the right edge while it is still off screen.

var shark: Shark:
	get:
		return item as Shark


func _draw() -> void:
	var rx: float = look("body_rx")
	var ry: float = look("body_ry")
	if warning() and position.x > view_width - marker_edge():
		draw_marker(Vector2(local_x(view_width - marker_edge()), 0.0))
	draw_set_transform(Vector2.ZERO, shark.spin)
	var fin := PackedVector2Array([Vector2(-rx * 0.1, -ry * 0.8), Vector2(rx * 0.3, -ry - look("fin_px")),
		Vector2(rx * 0.45, -ry * 0.7)])
	draw_colored_polygon(fin, tint("color"))
	fill_ellipse(Vector2.ZERO, rx, ry, tint("color"))
	draw_circle(Vector2(-rx * 0.6, -ry * 0.25), outline() * 1.5, ink())
	draw_set_transform(Vector2.ZERO)
