class_name SeabedStrips
extends Node2D
## The sand floor (data/depth.json, the "floor" layer): one band of quiet spans cut from the painted seabed strips,
## laid end to end horizontally (never mirrored or stacked), each fading in over the end of the one before and bent
## column by column so its sand top (the manifest's sand_top) follows the run's Seabed, the line Puff and the hazards
## meet.
## Behind the band's soft lower edge, plain sand down to the bottom of the screen: one point of one strip read through
## a deep mip (fill_lod: the sand's average colour, so no painted detail repeats), darkening with depth.

var _spec: Dictionary
var _seabed: Seabed
var _distance: float = 0.0
## Per span: texture, sand top and the u range (source px) it uses.
var _spans: Array[Dictionary] = []
var _pitch: float
var _fill: RID
var _fill_material: ShaderMaterial
var _fill_texture: Texture2D
var _fill_uv: Vector2


## base: the layer's haze material, copied with fill_lod for the plain sand behind the band.
func setup(spec: Dictionary, base: ShaderMaterial) -> void:
	_spec = spec
	var scale: float = float(spec["scale"])
	var shortest: float = INF
	for span: Dictionary in spec["spans"]:
		var art: String = String(span["strip"])
		var entry: Dictionary = ArtSprite.entry(art)
		_spans.append({
			"texture": ArtSprite.texture_of(art), "top": float(entry["sand_top"]),
			"from": float(span["from"]), "to": float(span["to"]),
		})
		shortest = minf(shortest, (float(span["to"]) - float(span["from"])) * scale)
	_pitch = shortest - float(spec["feather_px"])
	_fill_texture = ArtSprite.texture_of(String(spec["fill_strip"]))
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


## The material of the plain sand fill, so the layer's haze toggle reaches it.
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
		_add_piece(k, float(k) * _pitch - _distance, view.y)


# One span, picked by a hash of its place so the floor looks the same every time it is drawn.
func _add_piece(k: int, left: float, bottom: float) -> void:
	var span: Dictionary = _spans[absi((k * 73856093) ^ int(_spec["seed"])) % _spans.size()]
	var tex: Texture2D = span["texture"]
	var scale: float = float(_spec["scale"])
	var tex_size: Vector2 = tex.get_size()
	var width: float = (float(span["to"]) - float(span["from"])) * scale
	var height: float = tex_size.y * scale
	var feather: float = float(_spec["feather_px"])
	var top: float = float(span["top"]) * scale - float(_spec["sink_px"])
	var fill_from: float = float(_spec["fill_from"]) * height
	var deep: float = float(_spec["deep_px"])
	var shade_deep: float = float(_spec["deep_shade"])
	var step: float = float(_spec["column_px"])
	var band := _Mesh.new()
	var fill := _Mesh.new()
	for c: int in ceili(width / step) + 1:
		var along: float = minf(float(c) * step, width)
		var x: float = left + along
		var y: float = _seabed.at(_distance + x) - top
		var u: float = (float(span["from"]) + along / scale) / tex_size.x
		# Only the left end fades: each span fades in over the opaque end of the one before, so a join never thins.
		var alpha: float = clampf(along / feather, 0.0, 1.0)
		band.column([Vector2(x, y), Vector2(x, y + height)], [Vector2(u, 0.0), Vector2(u, 1.0)], [1.0, 1.0], alpha)
		var low: float = maxf(bottom + 8.0, y + fill_from + deep)
		var fill_shade: float = lerpf(1.0, shade_deep, clampf((low - y - fill_from) / deep, 0.0, 1.0))
		fill.column([Vector2(x, y + fill_from), Vector2(x, low)], [_fill_uv, _fill_uv],
			[1.0, fill_shade], alpha)
	band.add_to(get_canvas_item(), tex)
	fill.add_to(_fill, _fill_texture)


# A strip of quads built column by column, two vertices (top, bottom) per column.
class _Mesh:
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	func column(at: Array[Vector2], uv: Array[Vector2], shade: Array[float], alpha: float) -> void:
		if not points.is_empty():
			var a: int = points.size() - 2
			indices.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
		for i: int in 2:
			points.append(at[i])
			uvs.append(uv[i])
			colors.append(Color(shade[i], shade[i], shade[i], alpha))

	func add_to(item: RID, tex: Texture2D) -> void:
		RenderingServer.canvas_item_add_triangle_array(
			item, indices, points, colors, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid()
		)
