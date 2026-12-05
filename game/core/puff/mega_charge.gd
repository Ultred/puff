class_name MegaCharge
extends RefCounted
## The Mega meter: skilled play fills it, a landed hit and idling drain it, and each Mega it starts costs more.

## Points toward the next Mega, 0 .. cost().
var points: float = 0.0
## Megas this meter started this run; each one raises the next cost.
var earned: int = 0

var _costs: Array[float] = []
var _ready_share: float
var _hit_cost: float
var _leak_after: float
var _leak_rate: float
var _idle: float = 0.0


func _init(tuning: TuningData) -> void:
	for cost: Variant in tuning.list("puff.mega.meter.costs"):
		_costs.append(float(cost))
	_ready_share = tuning.num("puff.mega.meter.ready_share")
	_hit_cost = tuning.num("puff.mega.meter.hit_cost")
	_leak_after = tuning.num("puff.mega.meter.leak_after_s")
	_leak_rate = tuning.num("puff.mega.meter.leak_per_s")


## What the next Mega needs; the last cost repeats.
func cost() -> float:
	return _costs[mini(earned, _costs.size() - 1)]


## Progress toward the next Mega, 0 .. 1.
func share() -> float:
	return points / cost()


## Almost full: the HUD pulses so the player knows a Mega is close.
func is_ready() -> bool:
	return share() >= _ready_share


func is_full() -> bool:
	return points >= cost()


## A trickle (not `skilled`) adds points without holding off the leak.
func fill(amount: float, skilled: bool = true) -> void:
	points = minf(cost(), points + amount)
	if skilled:
		_idle = 0.0


func lose_hit() -> void:
	points = maxf(0.0, points - _hit_cost)


func leak(dt: float) -> void:
	_idle += dt
	if _idle > _leak_after:
		points = maxf(0.0, points - _leak_rate * dt)


## The meter starts a Mega: it empties and the next one costs more.
func spend() -> void:
	points = 0.0
	earned += 1
	_idle = 0.0
