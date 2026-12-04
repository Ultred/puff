class_name WarmUp
extends RefCounted
## The first seconds of a run: a hit costs O2 instead of the run, then a moment of safety, and Puff can't faint.

var enabled: bool
## Seconds of safety left after a hit.
var invulnerable: float = 0.0
var o2_floor: float
var hit_cost: float
var hit_o2_min: float

var _duration: float
var _invulnerable_s: float


func _init(tuning: TuningData, on: bool) -> void:
	enabled = on
	o2_floor = tuning.num("puff.warm_up.o2_floor")
	hit_cost = tuning.num("puff.warm_up.hit_cost")
	hit_o2_min = tuning.num("puff.warm_up.hit_o2_min")
	_duration = tuning.num("puff.warm_up.duration_s")
	_invulnerable_s = tuning.num("puff.warm_up.invulnerable_s")


func is_on(run_time: float) -> bool:
	return enabled and run_time < _duration


func is_invulnerable() -> bool:
	return invulnerable > 0.0


func start_safety() -> void:
	invulnerable = _invulnerable_s


func tick(dt: float) -> void:
	invulnerable = maxf(0.0, invulnerable - dt)
