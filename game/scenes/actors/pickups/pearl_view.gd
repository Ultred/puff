class_name PearlView
extends PickupView
## Placeholder pearl: a round pearl with a rim (a clam's pearl is the same with its own size and rim colour).


func _draw() -> void:
	var r: float = look("radius_px")
	draw_circle(Vector2.ZERO, r, tint("color"))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, POINTS, tint("rim"), outline(), true)
	draw_circle(Vector2(-r * 0.35, -r * 0.35), r * 0.25, UiTokens.color(&"sticker"))
