class_name SeabirdView
extends HazardView
## The seabird: its shadow grows into place on the water as the warning, then the gull dives beak first, splashing in
## where the beak breaks the surface, and flies off.

var bird: Seabird:
	get:
		return item as Seabird

var _shadow: ArtSprite
var _bird: ArtSprite
var _beak_was: float = 0.0


func _build() -> void:
	_shadow = add_art("shadow")
	_bird = add_art("bird")


func _animate(_dt: float) -> void:
	var waiting: bool = hazard.phase == Hazard.Phase.WAIT
	_shadow.visible = not waiting
	_bird.visible = not waiting and not warning()
	var grown: float = clampf(phase_t / bird.num("warn_s"), 0.0, 1.0) if warning() else 1.0
	var leaving: float = phase_t / look("shadow_fade_s") if hazard.phase == Hazard.Phase.DONE else 0.0
	var shade: float = look("shadow_shade")
	_shadow.modulate = Color(shade, shade, shade, grown * clampf(1.0 - leaving, 0.0, 1.0))
	var size: float = lerpf(look("shadow_from"), 1.0, ease(grown, -2.0))
	_shadow.pose(Vector2(size, size), 0.0, Vector2(0.0, look("shadow_dy")))
	var beak: Vector2 = local(Vector2(hazard.x, bird.beak_y))
	_bird.pose(Vector2.ONE, deg_to_rad(look("dive_turn_deg")), beak)
	if _bird.visible and _beak_was < hazard.y and bird.beak_y >= hazard.y:
		burst("%s.splash" % hazard.kind, Vector2(hazard.x, hazard.y))
	_beak_was = bird.beak_y
