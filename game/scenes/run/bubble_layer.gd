class_name BubbleLayer
extends Node2D
## The bubble stream: each bubble drawn as the one big bubble cropped from the cut bubbles art (data/views.json
## "bubble"), sized to its radius and shifted by the run's scroll.

var _stream: BubbleStream
var _scroll: float = 0.0
var _blend: float = 1.0
var _texture: Texture2D
var _crop: Rect2
var _fill: float


func _ready() -> void:
	var look: Dictionary = Tuning.data.table("views.bubble")
	_texture = ArtSprite.texture_of(String(look["art"]))
	var crop: Array = look["crop_px"]
	_crop = Rect2(crop[0], crop[1], crop[2], crop[3])
	_fill = float(look["radius_share"])
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## `blend` is how far between the last two steps the picture is (0 .. 1), as for Puff.
func show_stream(stream: BubbleStream, scroll: float, blend: float) -> void:
	_stream = stream
	_scroll = scroll
	_blend = blend
	queue_redraw()


func _draw() -> void:
	if _stream == null:
		return
	var shift := Vector2(-_scroll, 0.0)
	for i: int in _stream.positions.size():
		var at: Vector2 = _stream.previous[i].lerp(_stream.positions[i], _blend) + shift
		var half: float = _stream.radii[i] / _fill
		draw_texture_rect_region(_texture, Rect2(at - Vector2(half, half), Vector2(half, half) * 2.0), _crop)
