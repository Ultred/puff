class_name MorayView
extends HazardView
## The moray in its rock: while it warns, a soft red glow (feathered at its edges, thinning toward the tip) shows how
## far it reaches; then the eel-and-rock piece lunges by stretching toward Puff (its extension from core) and settles
## back. The art is one piece, so the rock stretches too.

var moray: Moray:
	get:
		return item as Moray

var _body: ArtSprite


func _build() -> void:
	_body = add_art()


func _animate(_dt: float) -> void:
	var out: float = moray.extension
	var stretch := Vector2(lerpf(look("rest_x"), look("lunge_x"), out), lerpf(1.0, look("lunge_y"), out))
	_body.pose(stretch, deg_to_rad(look("lunge_turn_deg")) * out)


func _draw() -> void:
	if not warning():
		return
	var pad: float = look("zone_pad_px")
	var reach := Rect2(Vector2(-moray.num("head_dx") - pad, -moray.num("length") - pad),
		Vector2(moray.num("head_dx") + pad * 2.0, moray.num("length") + pad))
	draw_soft_rect(reach, tint("zone", look("zone_alpha")), look("zone_feather_px"), look("zone_top_share"))
