class_name HazardView
extends ActorView
## The view of one Hazard: its cut art and its warning (data/views.json "hazards"); each kind places and moves them.

var hazard: Hazard:
	get:
		return item as Hazard

## Seconds since the hazard last changed phase, for a warning that grows into place.
var phase_t: float = 0.0

var _seen_phase: int = -1


func anchor() -> Vector2:
	return Vector2(hazard.x, hazard.y)


func show_at(scroll: float, width: float) -> void:
	if hazard.phase != _seen_phase:
		_seen_phase = hazard.phase
		phase_t = 0.0
	else:
		phase_t += get_process_delta_time()
	super.show_at(scroll, width)


func warning() -> bool:
	return hazard.phase == Hazard.Phase.WARN


## A frame player of the look under `key` (data/views.json), at the kind's "fps" when it gives one.
func add_anim(key: String = "body", size: Vector2 = Vector2.ZERO) -> FrameAnim:
	var player: FrameAnim = FrameAnim.of(Tuning.data.table(_path + key), size)
	if has_look("fps"):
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
