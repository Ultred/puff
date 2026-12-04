class_name ActorView
extends Node2D
## Placeholder view of one core hazard or pickup until its ChatGPT cut-out lands: plain shapes from
## data/placeholders.json, drawn around anchor() and shifted by the run's scroll.

const POINTS := 24

## The core hazard or pickup it shows.
var item: RefCounted
## What the screen shows across, for markers pinned to its edges.
var view_width: float = 0.0

var _path: String


func setup(core_item: RefCounted, look_path: String) -> void:
	item = core_item
	_path = look_path


func show_at(scroll: float, width: float) -> void:
	view_width = width
	position = anchor() - Vector2(scroll, 0.0)
	queue_redraw()


## The item's world position (x includes distance).
func anchor() -> Vector2:
	assert(false, "%s says where it sits" % get_script().resource_path)
	return Vector2.ZERO


## A world position in this view's own space.
func local(world: Vector2) -> Vector2:
	return world - anchor()


## A screen x in this view's own space (markers at the edges).
func local_x(screen_x: float) -> float:
	return screen_x - position.x


func look(key: String) -> float:
	return Tuning.data.num(_path + key)


func tint(key: String, alpha: float = 1.0) -> Color:
	var color: Color = UiTokens.color(StringName(Tuning.data.text(_path + key)))
	color.a *= alpha
	return color


func ink() -> Color:
	return UiTokens.color(StringName(Tuning.data.text("placeholders.ink")))


func outline() -> float:
	return Tuning.data.num("placeholders.outline_px")


func fill_ellipse(center: Vector2, rx: float, ry: float, color: Color, rim: bool = true) -> void:
	draw_ellipse(center, rx, ry, color)
	if rim:
		draw_ellipse(center, rx, ry, ink(), false, outline(), true)


## A pulsing "!" sign: the warning that something is coming from off screen.
func draw_marker(at: Vector2) -> void:
	var size: float = Tuning.data.num("placeholders.marker.size_px")
	var pulse: float = 1.0 + 0.15 * sin(Time.get_ticks_msec() * 0.001 * Tuning.data.num("placeholders.marker.pulse_per_s"))
	var r: float = size * pulse
	var mark: Color = UiTokens.color(StringName(Tuning.data.text("placeholders.marker.ink")))
	draw_circle(at, r, UiTokens.color(StringName(Tuning.data.text("placeholders.marker.color"))))
	draw_arc(at, r, 0.0, TAU, POINTS, ink(), outline(), true)
	draw_rect(Rect2(at + Vector2(-r * 0.12, -r * 0.6), Vector2(r * 0.24, r * 0.75)), mark)
	draw_circle(at + Vector2(0.0, r * 0.45), r * 0.13, mark)


func marker_edge() -> float:
	return Tuning.data.num("placeholders.marker.edge_px")


## Half an ellipse: the top half (a dome, a clam's upper shell) or the bottom half.
func draw_dome(center: Vector2, rx: float, ry: float, color: Color, top: bool = true) -> void:
	var points := PackedVector2Array()
	var side: float = -1.0 if top else 1.0
	for i: int in POINTS + 1:
		var a: float = PI * i / POINTS
		points.append(center + Vector2(cos(a) * rx, side * sin(a) * ry))
	draw_colored_polygon(points, color)
	points.append(points[0])
	draw_polyline(points, ink(), outline(), true)
