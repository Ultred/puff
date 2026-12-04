class_name TileColumn
extends Node2D
## A cut piece repeated in whole copies down a band (a net's mesh, the Chef's cage), in its parent's logic px. The
## copies hang from an anchor row, so when the band's ends move they slide along with it instead of stretching; `fit`
## instead squeezes them a little so a whole number of copies fills the band. One run of rows can fade (under a bulge).

## Logic px per texture px across; down it is times the fit's stretch.
var unit: float = 1.0
## The fit's stretch down (1 when the copies keep their shape).
var stretch: float = 1.0
## The piece's size in texture px.
var piece: Vector2 = Vector2.ZERO

var _parts: Array[Sprite2D] = []
var _band: Vector2 = Vector2.ZERO
var _anchor: float = 0.0
var _fade: Vector3 = Vector3(0.0, 0.0, 1.0)


## `entry` is a manifest piece (texture, size); `origin_x` (texture px) is drawn at x = 0.
func setup(entry: Dictionary, logic_per_px: float, origin_x: float) -> void:
	unit = logic_per_px
	piece = Vector2(float(entry["size"][0]), float(entry["size"][1]))
	var tex: Texture2D = FrameAnim.piece_texture(entry)
	for _i: int in 3:
		var part := Sprite2D.new()
		part.texture = tex
		part.centered = false
		part.region_enabled = true
		part.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		# The region runs past the texture and wraps, which is what repeats the copies.
		part.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		part.offset = Vector2(-origin_x, 0.0)
		add_child(part)
		_parts.append(part)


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
	_layout()


## Rows from..to (logic px) drawn at `alpha`; alpha 1 shows the band whole.
func fade(from: float, to: float, alpha: float) -> void:
	_fade = Vector3(from, to, alpha)
	_layout()


func _layout() -> void:
	var a: float = clampf(_fade.x, _band.x, _band.y)
	var b: float = clampf(_fade.y, a, _band.y)
	var cuts: Array[float] = [_band.x, a, b, _band.y]
	for i: int in 3:
		_segment(_parts[i], cuts[i], cuts[i + 1])
	_parts[1].modulate.a = _fade.z


func _segment(part: Sprite2D, from: float, to: float) -> void:
	part.visible = to - from > 0.01
	if not part.visible:
		return
	var down: float = unit * stretch
	part.region_rect = Rect2(0.0, fposmod((from - _anchor) / down, piece.y), piece.x, (to - from) / down)
	part.position = Vector2(0.0, from)
	part.scale = Vector2(unit, down)
