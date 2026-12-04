class_name ReefLayer
extends Node2D
## One parallax layer of placeholder reef: rocks along the floor, drawn over two tiles so the wrap never shows.

@export var speed_factor: float = 1.0
@export var color: Color = Color.WHITE
@export var rock_height: float = 80.0
@export var rock_count: int = 6

var tile_width: float = 960.0
var floor_y: float = 540.0


## Follows the run's scroll (the distance shown on screen), slower for far layers.
func scroll_to(distance: float) -> void:
	position.x = -fposmod(distance * speed_factor, tile_width)


func _draw() -> void:
	var step: float = tile_width / rock_count
	for tile: int in 2:
		for i: int in rock_count:
			var left: float = tile * tile_width + i * step
			var height: float = rock_height * (0.5 + 0.5 * absf(sin(i * 2.3 + rock_height)))
			var peak := Vector2(left + step * 0.5, floor_y - height)
			draw_colored_polygon(PackedVector2Array([Vector2(left, floor_y), peak, Vector2(left + step, floor_y)]), color)
