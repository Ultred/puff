class_name FishingNetView
extends HazardView
## Placeholder fishing net: a rope mesh from its top to its bottom; gone once smashed.

var net: FishingNet:
	get:
		return item as FishingNet


func _draw() -> void:
	if net.smashed:
		return
	var w: float = look("half_width_px")
	var box := Rect2(Vector2(-w, net.top - hazard.y), Vector2(w * 2.0, net.bottom - net.top))
	var mesh: float = look("mesh_px")
	var y: float = box.position.y
	while y < box.end.y:
		draw_line(Vector2(-w, y), Vector2(w, minf(y + w * 2.0, box.end.y)), tint("color"), outline(), true)
		draw_line(Vector2(w, y), Vector2(-w, minf(y + w * 2.0, box.end.y)), tint("color"), outline(), true)
		y += mesh
	draw_rect(box, tint("color"), false, outline() * 1.5)
