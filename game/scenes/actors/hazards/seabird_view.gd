class_name SeabirdView
extends HazardView
## Placeholder seabird: its shadow on the water warns, then a bird dives with its beak down and flies off.

var bird: Seabird:
	get:
		return item as Seabird


func _draw() -> void:
	if hazard.phase == Hazard.Phase.WAIT:
		return
	if warning():
		fill_ellipse(Vector2(0.0, look("shadow_ry") * 2.0), look("shadow_rx"), look("shadow_ry"), tint("shadow"), false)
		return
	var beak: Vector2 = local(Vector2(hazard.x, bird.beak_y))
	var body: Vector2 = beak - Vector2(0.0, bird.num("beak_up"))
	var r: float = look("body_px")
	draw_colored_polygon(PackedVector2Array([body + Vector2(-r * 0.4, r * 0.5), beak, body + Vector2(r * 0.4, r * 0.5)]),
		tint("beak"))
	fill_ellipse(body + Vector2(-r * 1.1, -r * 0.3), r * 1.1, r * 0.35, tint("color"))
	fill_ellipse(body + Vector2(r * 1.1, -r * 0.3), r * 1.1, r * 0.35, tint("color"))
	fill_ellipse(body, r * 0.7, r, tint("color"))
