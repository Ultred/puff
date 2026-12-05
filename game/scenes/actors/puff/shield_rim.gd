class_name ShieldRim
extends Node2D
## The little bubbles living on the shield bubble's rim (art/approved/sprites/shield_rim_bubble.png): a few glide round
## it, each at its own speed and phase, bobbing in and out of the rim, wobbling through the four drawings at its own
## offset and squashed a little along its way. Every few seconds the highest one lets go, floats up and fades while a
## new one grows in from nothing on the rim. In Mega there are fewer and they are fainter. Seeded, and moved only by
## the shield's step. Numbers: data/puff_rig.json "shield.rim" and "shield.mega".

## How many have let go since the last reset (a test counts them).
var drifts: int = 0

var _cfg: Dictionary
var _mega: Dictionary
var _rng := RandomNumberGenerator.new()
var _bubbles: Array[RimBubble] = []
var _t: float = 0.0
var _until: float = 0.0


class RimBubble:
	var sprite: FrameAnim
	var angle: float = 0.0
	var turn: float = 0.0
	var bob_hz: float = 0.0
	var phase: float = 0.0
	var frame_at: float = 0.0
	var grow: float = 1.0
	## Let go: it floats freely at `at` until its life ends; a free bubble past its life is a spare.
	var free: bool = false
	var life: float = 0.0
	var at: Vector2 = Vector2.ZERO


func setup(cfg: Dictionary, mega: Dictionary) -> void:
	_cfg = cfg
	_mega = mega
	# One spare beyond the count, so a new bubble can grow while the last one floats away.
	for _i: int in int(cfg["count"]) + 1:
		var bubble := RimBubble.new()
		bubble.sprite = FrameAnim.of(cfg, Vector2(1.0, 0.0))
		bubble.sprite.visible = false
		add_child(bubble.sprite)
		_bubbles.append(bubble)
	reset()


func reset() -> void:
	_rng.seed = int(_cfg["seed"])
	drifts = 0
	_t = 0.0
	_until = _span("every_s")
	var count: int = int(_cfg["count"])
	for i: int in _bubbles.size():
		var bubble: RimBubble = _bubbles[i]
		_place(bubble, TAU * float(i) / float(count) + deg_to_rad(_span("jitter_deg")), 1.0)
		bubble.free = i >= count
		bubble.life = INF
		bubble.sprite.visible = false


## `rim` maps the unit circle to the shield's rim as drawn now, `size` is its radius and `alpha` 0 puts every bubble
## away (no shield, a hit, or the speed teardrop's own bubbles taking over), `mega` 0..1 Mega's lighter bubble.
func step(rim: Transform2D, size: float, alpha: float, dt: float, mega: float = 0.0) -> void:
	if alpha <= 0.01:
		for bubble: RimBubble in _bubbles:
			bubble.sprite.visible = false
		return
	_t += dt
	_until -= dt
	if _until <= 0.0:
		_until = _span("every_s") if _let_go(rim) else float(_cfg["retry_s"])
	var drift: Dictionary = _cfg["drift"]
	var light: float = alpha * lerpf(1.0, float(_mega["rim_alpha"]) / float(_cfg["alpha"]), mega)
	for i: int in _bubbles.size():
		var bubble: RimBubble = _bubbles[i]
		# Mega fades the bubbles past its count out.
		var shown: float = light * (1.0 - mega if i >= int(_mega["rim_count"]) else 1.0)
		if bubble.free:
			_float(bubble, drift, size, shown, dt)
			continue
		bubble.grow = minf(1.0, bubble.grow + dt / float(_cfg["grow_s"]))
		bubble.angle += bubble.turn * dt
		var bob: float = float(_cfg["bob_r"]) * sin(TAU * bubble.bob_hz * _t + bubble.phase)
		bubble.at = rim * (Vector2.from_angle(bubble.angle) * (1.0 + float(_cfg["out_r"]) + bob))
		var way: Vector2 = rim.basis_xform(Vector2.from_angle(bubble.angle + signf(bubble.turn) * PI * 0.5))
		_show_bubble(bubble, size * ease(bubble.grow, float(_cfg["grow_ease"])), way.normalized(), shown)


# The rim bubble nearest the top lets go and a spare grows in on the rim in its place; false when no spare is free yet.
func _let_go(rim: Transform2D) -> bool:
	var spare: RimBubble = null
	var top: RimBubble = null
	for bubble: RimBubble in _bubbles:
		if bubble.free and bubble.life >= float(_cfg["drift"]["life_s"]):
			spare = bubble
		elif not bubble.free and (top == null or sin(bubble.angle) < sin(top.angle)):
			top = bubble
	if spare == null or top == null:
		return false
	top.free = true
	top.life = 0.0
	top.at = rim * Vector2.from_angle(top.angle)
	spare.free = false
	_place(spare, _rng.randf_range(0.0, TAU), 0.0)
	drifts += 1
	return true


func _place(bubble: RimBubble, angle: float, grow: float) -> void:
	bubble.angle = angle
	bubble.turn = deg_to_rad(_span("deg_s"))
	bubble.bob_hz = _span("bob_hz")
	bubble.phase = _rng.randf_range(0.0, TAU)
	bubble.frame_at = _rng.randf_range(0.0, float(bubble.sprite.count()))
	bubble.grow = grow


# Let go: it rises and drifts back with the water, swaying a little, and fades at the end of its life.
func _float(bubble: RimBubble, drift: Dictionary, size: float, alpha: float, dt: float) -> void:
	var life_s: float = float(drift["life_s"])
	if bubble.life >= life_s:
		bubble.sprite.visible = false
		return
	bubble.life += dt
	var sway: float = sin(bubble.life * TAU * float(drift["sway_hz"])) * float(drift["sway_r"])
	bubble.at += Vector2(sway - float(drift["back_r"]), -float(drift["rise_r"])) * size * dt
	var fade: float = clampf((life_s - bubble.life) / float(drift["fade_s"]), 0.0, 1.0)
	_show_bubble(bubble, size, Vector2.UP, alpha * fade)


# Drawn `size` * r_share across its radius, on its own wobble drawing, stretched a little along `way`.
func _show_bubble(bubble: RimBubble, size: float, way: Vector2, alpha: float) -> void:
	var sprite: FrameAnim = bubble.sprite
	sprite.show_frame(int(floor(_t * float(_cfg["fps"]) + bubble.frame_at)) % sprite.count())
	var stretch: float = 1.0 + float(_cfg["squash"]) * (way.x * way.x - way.y * way.y)
	var wide: float = float(_cfg["r_share"]) * size / float(_cfg["ring"])
	sprite.pose(Vector2(stretch, 1.0 / stretch) * wide, 0.0, bubble.at)
	sprite.modulate = Color(1.0, 1.0, 1.0, float(_cfg["alpha"]) * alpha)
	sprite.visible = wide > 0.0 and alpha > 0.001


func _span(key: String) -> float:
	var span: Array = _cfg[key]
	return _rng.randf_range(float(span[0]), float(span[1]))
