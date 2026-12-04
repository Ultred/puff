class_name UiMotion
extends RefCounted
## The Painted Planks motion: wood presses down and springs back, signs swing in on their rope, words pop.
## Every timing comes from the motion tokens; every overshoot is an ease-out-back tuned to an exact peak.


static var _back_s: Dictionary = {}


## Ease-out-back whose peak overshoots by `overshoot` (0.08 = 8%); s solves 4s^3 / 27(s+1)^2 = overshoot, found once.
static func back_out(t: float, overshoot: float) -> float:
	if not _back_s.has(overshoot):
		var lo: float = 0.0
		var hi: float = 4.0
		for i: int in 24:
			var mid: float = (lo + hi) * 0.5
			if 4.0 * mid * mid * mid / (27.0 * (mid + 1.0) * (mid + 1.0)) < overshoot:
				lo = mid
			else:
				hi = mid
		_back_s[overshoot] = lo
	var s: float = _back_s[overshoot]
	var u: float = t - 1.0
	return 1.0 + (s + 1.0) * u * u * u + s * u * u


## Tweens `property` of `node` from `from` to `to` with the overshooting ease.
static func spring(
	node: Node, property: NodePath, from: Variant, to: Variant, seconds: float, overshoot: float
) -> Tween:
	var tween: Tween = node.create_tween()
	tween.tween_method(func(t: float) -> void: node.set_indexed(property, lerp(from, to, back_out(t, overshoot))),
		0.0, 1.0, seconds)
	return tween


static func press(face: Control, rest_y: float) -> void:
	_stop(face)
	var tween: Tween = face.create_tween()
	tween.tween_property(face, ^"position:y", rest_y + UiTokens.motion(&"press_px"), UiTokens.motion(&"press_in_s"))
	face.set_meta(&"motion", tween)


static func release(face: Control, rest_y: float) -> void:
	_stop(face)
	var tween: Tween = spring(face, ^"position:y", face.position.y, rest_y,
		UiTokens.motion(&"press_out_s"), UiTokens.motion(&"press_overshoot"))
	face.set_meta(&"motion", tween)


## Swings a sign in on its rope: from the start angle to rest around its pivot, settling in the swing time.
static func swing_in(sign: Control) -> void:
	_stop(sign)
	var from: float = deg_to_rad(UiTokens.motion(&"swing_from_deg"))
	sign.set_meta(&"motion", spring(sign, ^"rotation", from, 0.0,
		UiTokens.motion(&"swing_s"), UiTokens.motion(&"swing_overshoot")))


## Pops a node from a start scale (zero for a new word, larger for a pip lighting up) to full size, around
## `pivot` (the node's middle when not given).
static func pop(node: Control, from_scale: float, seconds: float, pivot: Vector2 = Vector2(-1.0, -1.0)) -> Tween:
	_stop(node)
	node.pivot_offset = node.size * 0.5 if pivot.x < 0.0 else pivot
	var tween: Tween = spring(node, ^"scale", Vector2.ONE * from_scale, Vector2.ONE, seconds,
		UiTokens.motion(&"swing_overshoot"))
	node.set_meta(&"motion", tween)
	return tween


static func _stop(node: Node) -> void:
	if node.has_meta(&"motion"):
		var old: Tween = node.get_meta(&"motion")
		if old != null and old.is_valid():
			old.kill()
