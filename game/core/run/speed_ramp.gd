class_name SpeedRamp
extends RefCounted
## The base run speed, rising with distance up to a ceiling; the generator spaces obstacles by it too.

var _start: float
var _per_px: float
var _max: float


func _init(tuning: TuningData) -> void:
	_start = tuning.num("field.base_scroll_speed")
	_per_px = tuning.num("puff.speed.ramp_per_px")
	_max = tuning.num("puff.speed.ramp_max")


func at(distance: float) -> float:
	return minf(_max, _start + distance * _per_px)
