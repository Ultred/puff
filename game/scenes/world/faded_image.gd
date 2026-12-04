class_name FadedImage
extends Node2D
## One tile of a wide painted layer that repeats without a seam or a mirror: the image's first (width - fade_px) px,
## with its last fade_px laid over the tile's start and fading out, so each tile carries on exactly where the one
## before it ends and the join is a cross-fade inside one tile.

var texture: Texture2D
## The image's size on the field.
var size: Vector2
var fade_px: float


## The tile's width: how often the layer repeats.
func period() -> float:
	return size.x - fade_px


func _draw() -> void:
	var p: float = period()
	var split: float = p / size.x
	var solid := Color.WHITE
	var clear := Color(1, 1, 1, 0)
	draw_primitive(
		PackedVector2Array([Vector2(0, 0), Vector2(p, 0), Vector2(p, size.y), Vector2(0, size.y)]),
		PackedColorArray([solid, solid, solid, solid]),
		PackedVector2Array([Vector2(0, 0), Vector2(split, 0), Vector2(split, 1), Vector2(0, 1)]), texture
	)
	draw_primitive(
		PackedVector2Array([Vector2(0, 0), Vector2(fade_px, 0), Vector2(fade_px, size.y), Vector2(0, size.y)]),
		PackedColorArray([solid, clear, clear, solid]),
		PackedVector2Array([Vector2(split, 0), Vector2(1, 0), Vector2(1, 1), Vector2(split, 1)]), texture
	)
