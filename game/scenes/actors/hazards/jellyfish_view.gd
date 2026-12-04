class_name JellyfishView
extends HazardView
## Placeholder jellyfish: a bell with its tentacles hanging down to the bottom of its band; faded once smashed.

var jelly: Jellyfish:
	get:
		return item as Jellyfish


func _draw() -> void:
	modulate.a = Tuning.data.num("placeholders.lost_alpha") if jelly.smashed else 1.0
	var r: float = look("bell_px")
	var count: int = int(look("tentacles"))
	var length: float = jelly.bottom - hazard.y
	var sway: float = sin(Time.get_ticks_msec() * 0.003) * r * 0.3
	for i: int in count:
		var tx: float = lerpf(-r * 0.7, r * 0.7, float(i) / maxf(1.0, count - 1.0))
		draw_polyline(PackedVector2Array([Vector2(tx, 0.0), Vector2(tx + sway, length * 0.5), Vector2(tx, length)]),
			tint("color"), outline() * 1.5, true)
	draw_dome(Vector2.ZERO, r, r, tint("color"), true)
