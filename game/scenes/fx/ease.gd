class_name Ease
extends RefCounted
## Small shared motion helpers for views and the HUD: exponential smoothing and the decaying shake.


## `value` eased toward `target`, closing most of the gap in about `tau` seconds whatever the frame rate; no easing when
## tau is not above zero.
static func toward(value: float, target: float, dt: float, tau: float) -> float:
	return value + (target - value) * (1.0 - exp(-dt / tau)) if tau > 0.0 else target


## A shake `t` seconds into a pulse of `length` seconds: `px` wide at the start, `hz` fast, `y_share` of it up and down,
## fading to nothing at the end.
static func shake(t: float, length: float, hz: float, px: float, y_share: float) -> Vector2:
	if t >= length:
		return Vector2.ZERO
	var k: float = 1.0 - t / length
	var phase: float = TAU * t * hz
	return Vector2(sin(phase), y_share * cos(phase * 1.31)) * px * k * k
