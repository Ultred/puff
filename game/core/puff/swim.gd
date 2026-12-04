class_name Swim
extends RefCounted
## Up and down: hold to swim up, let go to drift down; a big Puff is heavier, rises slower and sinks faster.

var y: float
var vy: float = 0.0

var _events: Array[Dictionary]
var _surface_y: float
var _lift: float
var _lift_lost_when_big: float
var _sink: float
var _sink_added_when_big: float
var _mega_lift: float
var _damping: float
var _max_rise: float
var _max_sink: float
var _surface_gap: float
var _surface_share: float
var _floor_gap: float
var _floor_share: float
var _bounce: float
var _thud_speed: float


func _init(tuning: TuningData, events: Array[Dictionary]) -> void:
	_events = events
	_surface_y = tuning.num("field.surface_y")
	y = tuning.num("puff.swim.start_y")
	_lift = tuning.num("puff.swim.lift")
	_lift_lost_when_big = tuning.num("puff.swim.lift_lost_when_big")
	_sink = tuning.num("puff.swim.sink")
	_sink_added_when_big = tuning.num("puff.swim.sink_added_when_big")
	_mega_lift = tuning.num("puff.swim.mega_lift")
	_damping = tuning.num("puff.swim.damping_per_s")
	_max_rise = tuning.num("puff.swim.max_rise")
	_max_sink = tuning.num("puff.swim.max_sink")
	_surface_gap = tuning.num("puff.swim.surface_gap")
	_surface_share = tuning.num("puff.swim.surface_radius_share")
	_floor_gap = tuning.num("puff.swim.floor_gap")
	_floor_share = tuning.num("puff.swim.floor_radius_share")
	_bounce = tuning.num("puff.swim.floor_bounce")
	_thud_speed = tuning.num("puff.swim.thud_speed")


func step(swimming: bool, size_amount: float, mega: bool, radius: float, floor_y: float, dt: float) -> void:
	var lift: float = _mega_lift if mega else _lift - _lift_lost_when_big * size_amount
	var sink: float = _sink + _sink_added_when_big * size_amount
	vy += (-lift if swimming else sink) * dt
	vy *= pow(_damping, dt)
	vy = clampf(vy, -_max_rise, _max_sink)
	y += vy * dt
	var top: float = _surface_y + _surface_gap + radius * _surface_share
	var bottom: float = floor_y - radius * _floor_share - _floor_gap
	if y < top:
		y = top
		vy = maxf(0.0, vy)
	if y > bottom:
		y = bottom
		if vy > _thud_speed:
			Events.add(_events, Events.THUD, {&"speed": vy})
		vy = -absf(vy) * _bounce
