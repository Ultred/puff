class_name JellyfishView
extends HazardView
## The jellyfish, sized so its bell and tentacles fill its band (top .. bottom), swaying from the bell; faded once
## smashed.

var jelly: Jellyfish:
	get:
		return item as Jellyfish

var _body: ArtSprite


func _build() -> void:
	_body = add_art("body", Vector2(0.0, jelly.bottom - jelly.top))


func _animate(_dt: float) -> void:
	modulate.a = Tuning.data.num("views.lost_alpha") if jelly.smashed else 1.0
	_body.pose(Vector2.ONE, sway(), Vector2(0.0, jelly.top - hazard.y) + bob())
