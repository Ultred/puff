class_name SeabedStrips
extends Node2D
## The sand floor (data/depth.json, the "floor" layer): the painted sand band (a seamless strip) laid end to end
## horizontally, never mirrored or stacked, each copy fading in over the last feather_px of the one before, and bent
## column by column so its sand top (the manifest's sand_top) follows the run's Seabed, the line Puff and the hazards
## meet. Where the band's foot ends above the bottom of the screen, it fades into plain sand: one point near the
## band's foot read through a deep mip (fill_lod, its average colour, so no painted detail repeats), darkening below.

var _spec: Dictionary
var _seabed: Seabed
var _distance: float = 0.0
var _texture: Texture2D
var _top: float
var _pitch: float
var _fill: RID
var _fill_material: ShaderMaterial
var _fill_uv: Vector2


## base: the layer's haze material, copied with fill_lod for the plain sand below the band.
func setup(spec: Dictionary, base: ShaderMaterial) -> void:
	_spec = spec
	var art: String = String(spec["strip"])
	_texture = ArtSprite.texture_of(art)
	_top = float(ArtSprite.entry(art)["sand_top"])
	_pitch = float(_texture.get_width()) * float(spec["scale"]) - float(spec["feather_px"])
	_fill_uv = Vector2(float(spec["fill_uv"][0]), float(spec["fill_uv"][1]))
	_fill_material = base.duplicate()
	_fill_material.set_shader_parameter(&"lod", float(spec["fill_lod"]))
	_fill = RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(_fill, get_canvas_item())
	RenderingServer.canvas_item_set_draw_behind_parent(_fill, true)
	RenderingServer.canvas_item_set_material(_fill, _fill_material.get_rid())


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _fill.is_valid():
		RenderingServer.free_rid(_fill)


## The material of the plain sand below the band, so the layer's haze toggle reaches it.
func fill_material() -> ShaderMaterial:
	return _fill_material


func show_floor(seabed: Seabed, distance: float) -> void:
	_seabed = seabed
	_distance = distance
	queue_redraw()


func _draw() -> void:
	if _seabed == null:
		return
	RenderingServer.canvas_item_clear(_fill)
	var view: Vector2 = get_viewport_rect().size
	var first: int = floori((_distance - _pitch * 2.0) / _pitch)
	var last: int = floori((_distance + view.x) / _pitch)
	for k: int in range(first, last + 1):
		_add_copy(float(k) * _pitch - _distance, view.y)


func _add_copy(left: float, bottom: float) -> void:
	var scale: float = float(_spec["scale"])
	var size: Vector2 = _texture.get_size() * scale
	var feather: float = float(_spec["feather_px"])
	var foot: float = float(_spec["foot_fade_px"])
	var foot_v: float = 1.0 - foot / size.y
	var top: float = _top * scale - float(_spec["sink_px"])
	var deep: float = float(_spec["deep_px"])
	var step: float = float(_spec["column_px"])
	var band := _Mesh.new()
	var fill := _Mesh.new()
	for c: int in ceili(size.x / step) + 1:
		var along: float = minf(float(c) * step, size.x)
		var x: float = left + along
		var y: float = _seabed.at(_distance + x) - top
		var u: float = along / size.x
		# Only the left end fades: each copy fades in over the opaque end of the one before, so a join never thins.
		var a: float = clampf(along / feather, 0.0, 1.0)
		band.column(
			[Vector2(x, y), Vector2(x, y + size.y - foot), Vector2(x, y + size.y)],
			[Vector2(u, 0.0), Vector2(u, foot_v), Vector2(u, 1.0)], [1.0, 1.0, 1.0], [a, a, 0.0]
		)
		var from: float = y + size.y - foot
		var low: float = maxf(bottom + 8.0, from + deep)
		var shade: float = lerpf(1.0, float(_spec["deep_shade"]), clampf((low - from) / deep, 0.0, 1.0))
		fill.column([Vector2(x, from), Vector2(x, low)], [_fill_uv, _fill_uv], [1.0, shade], [a, a])
	band.add_to(get_canvas_item(), _texture)
	fill.add_to(_fill, _texture)


# A strip of quads built column by column, the same number of vertices (top to bottom) in every column.
class _Mesh:
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var _rows: int = 0

	func column(at: Array[Vector2], uv: Array[Vector2], shade: Array[float], alpha: Array[float]) -> void:
		_rows = at.size()
		if not points.is_empty():
			var a: int = points.size() - _rows
			for r: int in _rows - 1:
				indices.append_array([a + r, a + _rows + r, a + r + 1, a + r + 1, a + _rows + r, a + _rows + r + 1])
		for i: int in _rows:
			points.append(at[i])
			uvs.append(uv[i])
			colors.append(Color(shade[i], shade[i], shade[i], alpha[i]))

	func add_to(item: RID, tex: Texture2D) -> void:
		RenderingServer.canvas_item_add_triangle_array(
			item, indices, points, colors, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid()
		)
