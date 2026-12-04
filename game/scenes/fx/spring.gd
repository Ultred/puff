class_name Spring
extends RefCounted
## A damped spring on one value. Impulses kick its velocity from wherever it is, so a reaction never snaps.

const MAX_SUBSTEP_S := 1.0 / 120.0

var value: float
var velocity: float = 0.0
var target: float

var _freq: float
var _damping: float
var _low: float
var _high: float


## `table` holds freq (rad/s), damping (ratio) and optional min/max around the rest value.
func _init(table: Dictionary, rest: float) -> void:
	value = rest
	target = rest
	_freq = float(table["freq"])
	_damping = float(table["damping"])
	_low = float(table.get("min", -INF))
	_high = float(table.get("max", INF))


## Adds velocity, scaled down by how far the value already sits toward that side's limit, so chains never smear.
func kick(impulse: float) -> void:
	var limit: float = _high if impulse > 0.0 else _low
	var room: float = absf(limit - target)
	var used: float = 0.0
	if is_finite(room) and room > 0.0 and (value - target) * impulse > 0.0:
		used = clampf(absf(value - target) / room, 0.0, 1.0)
	velocity += impulse * (1.0 - used)


func step(dt: float) -> void:
	var steps: int = maxi(1, ceili(dt / MAX_SUBSTEP_S))
	var h: float = dt / steps
	for _i: int in steps:
		var pull: float = -_freq * _freq * (value - target) - 2.0 * _damping * _freq * velocity
		velocity += pull * h
		value += velocity * h
	if value > _high:
		value = _high
		velocity = minf(velocity, 0.0)
	elif value < _low:
		value = _low
		velocity = maxf(velocity, 0.0)


## Looser or stiffer without a jump: only the pull changes, not the value or its velocity.
func set_freq(freq: float) -> void:
	_freq = freq


func settle(rest: float) -> void:
	value = rest
	target = rest
	velocity = 0.0
