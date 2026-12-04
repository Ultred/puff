class_name SharkView
extends HazardView
## The shark, facing Puff and bobbing as it swims; a "!" at the right edge while it is still off screen. A bonk squashes
## it flat, then it tumbles away (its spin from core).

var shark: Shark:
	get:
		return item as Shark

var _body: ArtSprite
var _bonked: bool = false


func _build() -> void:
	_body = add_art()


func _animate(_dt: float) -> void:
	if shark.bonked and not _bonked:
		_bonked = true
		kick_squash()
	_body.pose(squash(), shark.spin + sway(), bob())


func _draw() -> void:
	if warning() and position.x > view_width - marker_edge():
		draw_marker(Vector2(local_x(view_width - marker_edge()), 0.0))
