class_name SharkView
extends HazardView
## The shark, facing Puff and bobbing as it swims (its "!" while still off screen is every hazard's, HazardView). A
## bonk squashes it flat, then it tumbles away (its spin from core).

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
