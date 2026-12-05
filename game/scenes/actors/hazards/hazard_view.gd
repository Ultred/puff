class_name HazardView
extends ActorView
## The view of one Hazard: its cut art and its warning (data/views.json "hazards"); each kind places and moves them.

const GRADE := preload("res://scenes/actors/hazards/grade.gdshader")

var hazard: Hazard:
	get:
		return item as Hazard

## Seconds since the hazard last changed phase, for a warning that grows into place.
var phase_t: float = 0.0

var _seen_phase: int = -1
# Drawn above the kind's own art; shows while the hazard warns from past the right edge.
var _edge := Node2D.new()
var _edge_t: float = -1.0
var _smash: FrameAnim
var _smash_t: float = -1.0


func anchor() -> Vector2:
	return Vector2(hazard.x, hazard.y)


func show_at(scroll: float, width: float) -> void:
	if _edge.get_parent() == null:
		_edge.z_index = 100
		_edge.draw.connect(_draw_edge)
		add_child(_edge)
	if hazard.phase != _seen_phase:
		_seen_phase = hazard.phase
		phase_t = 0.0
	else:
		phase_t += get_process_delta_time()
	super.show_at(scroll, width)
	var off_screen: bool = hazard.threatens() and position.x > view_width - marker_edge()
	_edge_t = (maxf(_edge_t, 0.0) + get_process_delta_time()) if off_screen else -1.0
	_edge.queue_redraw()


# Warned while still off screen (fast play): the "!" slides in at the right edge at its height, until it shows itself.
func _draw_edge() -> void:
	if _edge_t < 0.0:
		return
	var u: float = clampf(_edge_t / Tuning.data.num("views.marker.slide_s"), 0.0, 1.0)
	var slide: float = Tuning.data.num("views.marker.slide_px") * (1.0 - u) * (1.0 - u)
	var edge: float = marker_edge()
	var at_y: float = clampf(hazard.warn_y(), edge, Tuning.data.num("field.height") - edge)
	draw_marker(Vector2(local_x(view_width - edge) + slide, at_y - position.y), _edge)


## Whether the off-screen "!" is showing (fast play), for tests and probes.
func edge_marker_on() -> bool:
	return _edge_t >= 0.0


func warning() -> bool:
	return hazard.phase == Hazard.Phase.WARN


## A material that grades a piece toward the world from the kind's "grade" table (data/views.json): saturation and
## value, and when given tint (colour) + tint_amount, and foot [from, to, alpha] (see grade.gdshader).
func grade_material() -> ShaderMaterial:
	var grade: Dictionary = Tuning.data.table(_path + "grade")
	var mat := ShaderMaterial.new()
	mat.shader = GRADE
	for key: String in ["saturation", "value", "tint_amount"]:
		if grade.has(key):
			mat.set_shader_parameter(StringName(key), float(grade[key]))
	if grade.has("tint"):
		mat.set_shader_parameter(&"tint", Color(float(grade["tint"][0]), float(grade["tint"][1]), float(grade["tint"][2])))
	if grade.has("foot"):
		mat.set_shader_parameter(&"foot_from", float(grade["foot"][0]))
		mat.set_shader_parameter(&"foot_to", float(grade["foot"][1]))
		mat.set_shader_parameter(&"foot_alpha", float(grade["foot"][2]))
	return mat


## A frame player of the look under `key` (data/views.json), at the kind's "fps" when it gives one.
func add_anim(key: String = "body", size: Vector2 = Vector2.ZERO) -> FrameAnim:
	var player: FrameAnim = FrameAnim.of(Tuning.data.table(_path + key), size)
	if has_look(key + ".fps"):
		player.fps = look(key + ".fps")
	elif has_look("fps"):
		player.fps = look("fps")
	player.show_behind_parent = true
	add_child(player)
	return player


## A sprite of a cut piece (a manifest entry: texture, size) at `logic_per_px`, hung at `hinge` (texture px).
func add_piece(entry: Dictionary, logic_per_px: float, hinge: Vector2, parent: Node = self) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = FrameAnim.piece_texture(entry)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.centered = false
	sprite.offset = -hinge
	sprite.scale = Vector2.ONE * logic_per_px
	sprite.show_behind_parent = true
	parent.add_child(sprite)
	return sprite


## The kind's smash drawing (data "smash": anim, size_px, fps, hold_s, fade_s), hidden until show_smash().
func add_smash() -> FrameAnim:
	_smash = add_anim("smash")
	_smash.visible = false
	return _smash


## Once the core has recorded a Mega smash (hazard.beaten), plays the smash drawing from the base point `at` (view
## space): its frames, a hold on the last one (the pile), then a fade. Returns whether it is playing; the kind hides
## its own pieces when it is.
func show_smash(at: Vector2, dt: float) -> bool:
	if _smash == null or hazard.beaten != &"smash":
		return false
	if _smash_t < 0.0:
		_smash_t = 0.0
		_smash.visible = true
		_smash.play(0)
	_smash_t += dt
	_smash.position = at
	_smash.advance(dt)
	var over: float = _smash_t - float(_smash.count()) / _smash.fps - look("smash.hold_s")
	_smash.modulate.a = 1.0 - clampf(over / look("smash.fade_s"), 0.0, 1.0)
	_smash.visible = _smash.modulate.a > 0.0
	return true


## A repeating column of a cut piece (TileColumn), behind the warnings.
func add_column(entry: Dictionary, logic_per_px: float, origin_x: float, parent: Node = self) -> TileColumn:
	var column := TileColumn.new()
	column.setup(entry, logic_per_px, origin_x)
	column.show_behind_parent = true
	parent.add_child(column)
	return column


## A warning glow over `rect`: `color` inside, fading to nothing over `feather` px past its edges (no hard edge),
## and toward its top to `top_share` of its strength (a reach that thins out toward its tip).
func draw_soft_rect(rect: Rect2, color: Color, feather: float, top_share: float = 1.0) -> void:
	var outer: Rect2 = rect.grow(feather)
	var xs: Array[float] = [outer.position.x, rect.position.x, rect.end.x, outer.end.x]
	var ys: Array[float] = [outer.position.y, rect.position.y, rect.end.y, outer.end.y]
	var clear := Color(color, 0.0)
	for i: int in 3:
		for j: int in 3:
			var points := PackedVector2Array()
			var colors := PackedColorArray()
			for corner: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				points.append(Vector2(xs[corner.x], ys[corner.y]))
				var inside: bool = corner.x in [1, 2] and corner.y in [1, 2]
				var strength: Color = Color(color, color.a * (top_share if corner.y == 1 else 1.0))
				colors.append(strength if inside else clear)
			draw_polygon(points, colors)
