class_name BuriedPearlView
extends PickupView
## The buried pearl: a mound of sand seated on the seabed (sunk sink_px into it), graded like the sand around it and
## toned to the strip's paint by shade; calm until Puff is within near_px across the screen, then glinting; once dug
## up it shows the pearl popped out, fading over open_s. One state shows at a time (data/views.json "buried_pearl").

var _near: ArtSprite
var _open: ArtSprite
var _taken_at: float = -1.0


func _build() -> void:
	_body = add_art()
	_near = add_art("near")
	_open = add_art("open")
	var shade: float = look("shade")
	for sprite: ArtSprite in [_body, _near, _open]:
		sprite.material = SeaWorld.floor_grade
		sprite.self_modulate = Color(shade, shade, shade)


func show_at(scroll: float, width: float) -> void:
	super.show_at(scroll, width)
	if pickup.taken:
		if _taken_at < 0.0:
			_taken_at = clock
		var shown: float = (clock - _taken_at) / look("open_s")
		visible = shown < 1.0
		modulate.a = 1.0 - shown


func _animate(_dt: float) -> void:
	var near: bool = absf(position.x - Tuning.data.num("field.puff_x")) < look("near_px")
	_body.visible = not pickup.taken and not near
	_near.visible = not pickup.taken and near
	_open.visible = pickup.taken
	for sprite: ArtSprite in [_body, _near, _open]:
		sprite.pose(Vector2.ONE, 0.0, Vector2(0.0, look("sink_px")))
