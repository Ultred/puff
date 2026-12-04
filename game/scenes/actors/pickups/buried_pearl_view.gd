class_name BuriedPearlView
extends PickupView
## Placeholder buried pearl: gold glints twinkling in the sand where it lies.


func _draw() -> void:
	var count: int = int(look("glints"))
	var spread: float = look("spread_px")
	var size: float = look("glint_px")
	for i: int in count:
		var at := Vector2(lerpf(-spread, spread, float(i) / maxf(1.0, count - 1.0)), -size * (0.5 + 0.5 * (i % 2)))
		var twinkle: float = 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.006 + i * 2.1)
		var s: float = size * twinkle
		draw_line(at - Vector2(s, 0.0), at + Vector2(s, 0.0), tint("color"), outline(), true)
		draw_line(at - Vector2(0.0, s), at + Vector2(0.0, s), tint("color"), outline(), true)
