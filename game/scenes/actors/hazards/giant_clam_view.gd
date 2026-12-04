class_name GiantClamView
extends HazardView
## Placeholder giant clam: two shells around the gap; while it closes, a dashed line leads to the pearl inside.

var clam: GiantClam:
	get:
		return item as GiantClam


func _draw() -> void:
	var half: float = clam.gap * 0.5
	var color: Color = tint("color") if not clam.smashed else tint("color").darkened(0.4)
	if clam.closing and hazard.phase != Hazard.Phase.DONE:
		var dash: float = look("dash_px")
		var x: float = -look("line_px")
		while x < 0.0:
			draw_line(Vector2(x, 0.0), Vector2(minf(x + dash, 0.0), 0.0), tint("line"), outline() * 1.5, true)
			x += dash * 2.0
	draw_dome(Vector2(0.0, -half), look("shell_rx"), look("shell_px"), color, true)
	draw_dome(Vector2(0.0, half), look("shell_rx"), look("shell_px"), color, false)
