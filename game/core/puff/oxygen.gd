class_name Oxygen
extends RefCounted
## O2: drains all the time, faster while puffing; at 0 Puff gasps for a moment, then faints.

var level: float
var capacity: float
## Seconds spent at 0 O2; a gulp resets it.
var gasp: float = 0.0

var _drain: float
var _inflate_drain: float
var _full_hold_drain: float
var _gasp_limit: float
var _gulp_o2: float
var _overflow_at: float


func _init(tuning: TuningData) -> void:
	capacity = tuning.num("puff.oxygen.capacity")
	_drain = tuning.num("puff.oxygen.drain_per_s")
	_inflate_drain = tuning.num("puff.oxygen.inflate_drain_per_s")
	_full_hold_drain = tuning.num("puff.oxygen.full_hold_drain_per_s")
	_gasp_limit = tuning.num("puff.oxygen.gasp_s")
	_gulp_o2 = tuning.num("puff.gulp.o2")
	_overflow_at = tuning.num("puff.gulp.overflow_at")
	level = capacity


func spend_inflating(dt: float) -> void:
	level -= _inflate_drain * dt


func drain(holding_full: bool, dt: float) -> void:
	if holding_full:
		level -= _full_hold_drain * dt
	level -= _drain * dt


func keep_at_least(minimum: float) -> void:
	level = maxf(level, minimum)


func refill() -> void:
	level = capacity


## Returns true once Puff has gasped at 0 O2 for too long.
func step_gasp(dt: float) -> bool:
	if level > 0.0:
		gasp = 0.0
		return false
	level = 0.0
	gasp += dt
	return gasp > _gasp_limit


## A gulped bubble; returns true when it overflowed (O2 was already nearly full).
func gulp() -> bool:
	gasp = 0.0
	var overflow: bool = level >= _overflow_at
	level = capacity if overflow else minf(capacity, level + _gulp_o2)
	return overflow
