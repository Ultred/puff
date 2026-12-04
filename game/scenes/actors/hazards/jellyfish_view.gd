class_name JellyfishView
extends HazardView
## The jellyfish swimming its cut pulse loop (data fps), sized so its bell and tentacles fill its band (top .. bottom),
## swaying from the bell; squashed when Puff meets it, faded once smashed. Graded toward the world (data grade: less
## saturation and value), so the big pink jelly never outshines Puff.

const GRADE := preload("res://scenes/actors/hazards/grade.gdshader")

var jelly: Jellyfish:
	get:
		return item as Jellyfish

var _body: FrameAnim
var _touched: bool = false


func _build() -> void:
	_body = add_anim("body", Vector2(0.0, jelly.bottom - jelly.top))
	var mat := ShaderMaterial.new()
	mat.shader = GRADE
	mat.set_shader_parameter(&"saturation", look("grade.saturation"))
	mat.set_shader_parameter(&"value", look("grade.value"))
	_body.material = mat


func _animate(dt: float) -> void:
	if jelly.touched and not _touched:
		_touched = true
		kick_squash()
	modulate.a = Tuning.data.num("views.lost_alpha") if jelly.smashed else 1.0
	_body.advance(dt)
	_body.pose(squash(), sway(), Vector2(0.0, jelly.top - hazard.y) + bob())
