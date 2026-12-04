class_name Score
extends RefCounted
## The run's score: one point per metre plus a bonus from going fast, pearls and the hazards Puff beats.

## Bonus points so far; the score adds the metres to it.
var bonus: float = 0.0

var _px_per_metre: float
var _fast_above: float
var _fast_rate: float
var _flow_share: float
var _award_flow_above: float
var _full_set_points: float


func _init(tuning: TuningData) -> void:
	_px_per_metre = tuning.num("score.px_per_metre")
	_fast_above = tuning.num("score.fast_above_mul")
	_fast_rate = tuning.num("score.fast_points_per_s")
	_flow_share = tuning.num("score.flow_award_share")
	_award_flow_above = tuning.num("score.award_flow_above_mul")
	_full_set_points = tuning.num("score.full_set_points")


## Call after each model step: going faster than the fast line earns points every second.
func tick(puff: PuffModel, dt: float) -> void:
	if puff.is_over:
		return
	var multiplier: float = puff.boost.multiplier
	if multiplier > _fast_above:
		bonus += dt * (multiplier - 1.0) * _fast_rate


## Points that FLOW doesn't multiply (a trail pearl, a Mega smash).
func add(points: float) -> void:
	bonus += points


## Points for beating something, raised by FLOW; doing it fast or in Mega also steps FLOW up. Returns the points given.
func award(points: float, puff: PuffModel) -> int:
	var given: int = flowed(points, puff.flow.level)
	bonus += given
	if is_fast(puff) or puff.mega.is_active():
		puff.flow.add()
	return given


## Going fast enough that beating something steps FLOW up (the "FAST!" moment).
func is_fast(puff: PuffModel) -> bool:
	return puff.boost.multiplier > _award_flow_above


## The last bubble of a set was gulped: points raised by FLOW, and always a FLOW step. Returns the points given.
func full_set(puff: PuffModel) -> int:
	var given: int = flowed(_full_set_points, puff.flow.level)
	bonus += given
	puff.flow.add()
	return given


func flowed(points: float, flow_level: int) -> int:
	return roundi(points * (1.0 + _flow_share * flow_level))


func metres(distance: float) -> int:
	return floori(distance / _px_per_metre)


func value(distance: float) -> int:
	return floori(distance / _px_per_metre + bonus)
