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


## One shadow per caster: Vector3(x, lowest y of the body, body width), all on the field. floor_at(x) is the floor's
## y under a screen x. drops (optional, one per caster) seat a shadow that far below that line, for things standing
## down in the sand.
func show_under(casters: Array[Vector3], floor_at: Callable, drops: Array[float] = []) -> void:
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
		var ground: float = float(floor_at.call(c.x)) + (drops[i] if i < drops.size() else 0.0)
		var height: float = maxf(ground - c.y, 0.0)
		var share: float = 1.0 - clampf(height / float(_cfg["fade_px"]), 0.0, 1.0)
		var across: float = c.z * float(_cfg["width"]) * lerpf(float(_cfg["min_scale"]), 1.0, share)
		s.position = Vector2(c.x, ground + float(_cfg["seat_dy"]))
		s.scale = Vector2(across, across * float(_cfg["height"])) / float(DepthFx.DOT_PX)
		s.modulate.a = float(_cfg["alpha"]) * share
		s.visible = share > 0.0
