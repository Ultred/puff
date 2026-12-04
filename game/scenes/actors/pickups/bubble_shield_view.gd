class_name BubbleShieldView
extends PickupView
## Placeholder Bubble Shield: a pale ring.


func _draw() -> void:
	var r: float = look("radius_px")
	draw_circle(Vector2.ZERO, r, tint("color", 0.35))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, POINTS, tint("color"), look("ring_px"), true)
