class_name ContactShadows
extends Node2D
## Soft shadows on the seabed under Puff and the hazards, full at the floor and gone fade_px above it
## (data/depth.json "shadow"). The soft dark ellipse stands in for the painted shadow smudge until it is rendered.

var _cfg: Dictionary
var _sprites: Array[Sprite2D] = []
var _dot: GradientTexture2D


func setup(cfg: Dictionary) -> void:
	_cfg = cfg
	_dot = DepthFx.soft_dot(Color.BLACK)


## One shadow per caster: Vector3(x, lowest y of the body, body width), all on the field.
func show_under(casters: Array[Vector3]) -> void:
	while _sprites.size() < casters.size():
		var s := Sprite2D.new()
		s.texture = _dot
		add_child(s)
		_sprites.append(s)
	for i: int in _sprites.size():
		var s: Sprite2D = _sprites[i]
		s.visible = i < casters.size()
		if not s.visible:
			continue
		var c: Vector3 = casters[i]
		var height: float = maxf(float(_cfg["floor_y"]) - c.y, 0.0)
		var share: float = 1.0 - clampf(height / float(_cfg["fade_px"]), 0.0, 1.0)
		var across: float = c.z * float(_cfg["width"]) * lerpf(float(_cfg["min_scale"]), 1.0, share)
		s.position = Vector2(c.x, float(_cfg["seat_y"]))
		s.scale = Vector2(across, across * float(_cfg["height"])) / float(DepthFx.DOT_PX)
		s.modulate.a = float(_cfg["alpha"]) * share
