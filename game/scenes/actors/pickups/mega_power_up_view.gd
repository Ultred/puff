class_name MegaPowerUpView
extends PickupView
## Placeholder Mega power-up: a yellow star.


func _draw() -> void:
	var r: float = look("radius_px")
	var tips: int = int(look("points"))
	var star := PackedVector2Array()
	for i: int in tips * 2:
		var reach: float = r if i % 2 == 0 else r * 0.45
		star.append(Vector2.from_angle(-PI * 0.5 + PI * i / tips) * reach)
	draw_colored_polygon(star, tint("color"))
	star.append(star[0])
	draw_polyline(star, ink(), outline(), true)
