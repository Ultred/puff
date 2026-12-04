class_name TileColumn
extends Node2D
## A cut piece repeated in whole copies down a band (a net's mesh, the Chef's cage), in its parent's logic px. The
## copies hang from an anchor row, so when the band's ends move they slide along with it instead of stretching; `fit`
## instead squeezes them a little so a whole number of copies fills the band. It can bow sideways around one row.

const BOW := preload("res://scenes/actors/hazards/bow.gdshader")

## Logic px per texture px across; down it is times the fit's stretch.
var unit: float = 1.0
## The fit's stretch down (1 when the copies keep their shape).
var stretch: float = 1.0
## The piece's size in texture px.
var piece: Vector2 = Vector2.ZERO

var _part := Sprite2D.new()
var _origin_x: float = 0.0
var _room: float = 0.0
var _band: Vector2 = Vector2.ZERO
var _anchor: float = 0.0


## `entry` is a manifest piece (texture, size); `origin_x` (texture px) is drawn at x = 0.
func setup(entry: Dictionary, logic_per_px: float, origin_x: float) -> void:
	unit = logic_per_px
	piece = Vector2(float(entry["size"][0]), float(entry["size"][1]))
	_origin_x = origin_x
	_part.texture = FrameAnim.piece_texture(entry)
	_part.centered = false
	_part.region_enabled = true
	_part.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# The region runs past the texture and wraps, which is what repeats the copies.
	_part.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(_part)


## Lets it bow up to `room` logic px sideways (bow()).
func allow_bow(room: float) -> void:
	_room = room / unit
	var mat := ShaderMaterial.new()
	mat.shader = BOW
	_part.material = mat


## One copy's height in logic px as drawn.
func period() -> float:
	return piece.y * unit * stretch


## Fills top..bottom with copies whose edges fall on anchor_y.
func show_band(top: float, bottom: float, anchor_y: float, fit: bool = false) -> void:
	_band = Vector2(top, bottom)
	_anchor = anchor_y
	stretch = 1.0
	var length: float = bottom - top
	if fit and length > 0.0:
		stretch = length / (maxf(1.0, roundf(length / (piece.y * unit))) * piece.y * unit)
	_part.visible = length > 0.01
	if not _part.visible:
		return
	var down: float = unit * stretch
	_part.region_rect = Rect2(-_room, fposmod((top - _anchor) / down, piece.y), piece.x + _room * 2.0, length / down)
	_part.offset = Vector2(-_origin_x - _room, 0.0)
	_part.position = Vector2(0.0, top)
	_part.scale = Vector2(unit, down)


## Pushes the mesh `push` logic px sideways at row `at`, easing to nothing `reach` px up and down (never past the
## band's ends, so its top and bottom stay put).
func bow(at: float, reach: float, push: float) -> void:
	var mat := _part.material as ShaderMaterial
	var down: float = unit * stretch
	mat.set_shader_parameter(&"push", clampf(push / unit, -_room, _room))
	mat.set_shader_parameter(&"centre", (at - _band.x) / down)
	mat.set_shader_parameter(&"reach_up", minf(reach, at - _band.x) / down)
	mat.set_shader_parameter(&"reach_down", minf(reach, _band.y - at) / down)
