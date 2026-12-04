class_name TigerSharkView
extends HazardView
## The tiger shark: a "!" at the left edge at Puff's height while it warns or chases from off screen, then the shark
## itself on Puff's tail, facing him, with a chasing wiggle.

var _body: ArtSprite


func _build() -> void:
	_body = add_art()


func _animate(_dt: float) -> void:
	_body.visible = hazard.phase != Hazard.Phase.WAIT and not warning()
	_body.pose(Vector2.ONE, sway(), bob())


func _draw() -> void:
	if hazard.phase == Hazard.Phase.WAIT:
		return
	if warning() or position.x < _body.shown.x * 0.5:
		draw_marker(Vector2(local_x(marker_edge()), 0.0))
