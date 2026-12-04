class_name O2TankView
extends PickupView
## Placeholder O2 tank: a blue capsule with a white band.


func _draw() -> void:
	var w: float = look("half_w_px")
	var h: float = look("half_h_px")
	var body := Rect2(Vector2(-w, -h + w), Vector2(w * 2.0, (h - w) * 2.0))
	draw_rect(body, tint("color"))
	draw_circle(Vector2(0.0, -h + w), w, tint("color"))
	draw_circle(Vector2(0.0, h - w), w, tint("color"))
	draw_rect(Rect2(Vector2(-w, -outline() * 2.0), Vector2(w * 2.0, outline() * 4.0)), tint("rim"))
