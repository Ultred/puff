class_name LayerFader
extends RefCounted
## Cross-fades a stack of layers (size keys, spike sets): the new one fades in over the old, then the old fade out.
## So some layer is always fully opaque and the stack never goes see-through, whichever way it changes.

var alphas: PackedFloat32Array
var current: int = -1

var _pending: int = -1
var _pending_s: float = 0.0


func _init(count: int) -> void:
	alphas.resize(count)


## `dwell_s` is how long a new target must hold before the fade starts, so a value hovering at a seam never flickers.
func step(target: int, fade_s: float, dwell_s: float, dt: float) -> void:
	if current < 0:
		snap(target)
		return
	if target == current:
		_pending = -1
	elif target != _pending:
		_pending = target
		_pending_s = 0.0
	else:
		_pending_s += dt
	if _pending >= 0 and _pending_s >= dwell_s:
		current = _pending
		_pending = -1
	var rate: float = dt / fade_s if fade_s > 0.0 else 1.0
	if alphas[current] < 1.0:
		alphas[current] = minf(1.0, alphas[current] + rate)
		return
	for i: int in alphas.size():
		if i != current:
			alphas[i] = maxf(0.0, alphas[i] - rate)


func snap(target: int) -> void:
	alphas.fill(0.0)
	current = target
	alphas[target] = 1.0
	_pending = -1
