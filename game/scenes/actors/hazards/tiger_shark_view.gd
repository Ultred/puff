class_name TigerSharkView
extends HazardView
## Placeholder tiger shark: a "!" at the left edge at Puff's height while it warns or chases from off screen,
## then a striped body on Puff's tail.

func _draw() -> void:
	if hazard.phase == Hazard.Phase.WAIT:
		return
	var rx: float = look("body_rx")
	var ry: float = look("body_ry")
	if warning() or position.x < rx:
		var at := Vector2(local_x(marker_edge()), 0.0)
		draw_marker(at)
		var tip: float = look("body_ry")
		draw_colored_polygon(PackedVector2Array([at + Vector2(tip * 1.2, -tip * 0.5), at + Vector2(tip * 1.9, 0.0),
			at + Vector2(tip * 1.2, tip * 0.5)]), tint("color"))
	if warning():
		return
	fill_ellipse(Vector2.ZERO, rx, ry, tint("color"))
	var stripes: int = int(look("stripes"))
	for i: int in stripes:
		var sx: float = lerpf(-rx * 0.5, rx * 0.3, float(i) / maxf(1.0, stripes - 1.0))
		draw_line(Vector2(sx, -ry * 0.8), Vector2(sx + rx * 0.08, ry * 0.3), tint("stripe"), outline() * 2.0, true)
	draw_circle(Vector2(rx * 0.6, -ry * 0.25), outline() * 1.5, ink())
