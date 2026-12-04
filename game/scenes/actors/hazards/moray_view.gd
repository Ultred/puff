class_name MorayView
extends HazardView
## Placeholder moray: a hole in the sand; while it warns, a red zone shows how far it reaches, then it lunges.

var moray: Moray:
	get:
		return item as Moray


func _draw() -> void:
	var pad: float = look("zone_pad_px")
	if warning():
		var reach := Rect2(Vector2(-moray.num("head_dx") - pad, -moray.num("length") - pad),
			Vector2(moray.num("head_dx") + pad * 2.0, moray.num("length") + pad))
		draw_rect(reach, tint("zone", look("zone_alpha")))
		draw_rect(reach, tint("zone"), false, outline())
	fill_ellipse(Vector2.ZERO, look("hole_rx"), look("hole_ry"), ink(), false)
	if moray.extension <= 0.0:
		return
	var head: Vector2 = local(moray.head)
	draw_line(Vector2.ZERO, head, ink(), look("body_px") + outline() * 2.0, true)
	draw_line(Vector2.ZERO, head, tint("color"), look("body_px"), true)
	draw_circle(head, look("head_px"), tint("color"))
	draw_arc(head, look("head_px"), 0.0, TAU, POINTS, ink(), outline(), true)
	draw_circle(head + Vector2(-look("head_px") * 0.4, -look("head_px") * 0.3), outline() * 1.5, ink())
