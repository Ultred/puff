class_name Mega
extends RefCounted
## Mega Puff: overflow gulps fill the charge; when full, Puff overfills and the meter drains as it blasts forward.

## The running Mega, full .. 0; above 0 Puff is giant and smashes everything.
var meter: float = 0.0
## Filled by overflow gulps; a full charge starts Mega.
var charge: float = 0.0
var full: float
## What Mega hands over to the normal boost when it runs out.
var end_jet: float
var end_multiplier: float

var _events: Array[Dictionary]
var _boosting: bool = false
var _charge_full: float
var _drain_boosting: float
var _drain_holding: float
var _speed_min: float
var _speed_gain: float
var _speed_holding: float
var _overflow_charge: float


func _init(tuning: TuningData, events: Array[Dictionary]) -> void:
	_events = events
	full = tuning.num("puff.mega.full")
	_charge_full = tuning.num("puff.mega.charge_full")
	_drain_boosting = tuning.num("puff.mega.drain_boosting_per_s")
	_drain_holding = tuning.num("puff.mega.drain_holding_per_s")
	_speed_min = tuning.num("puff.mega.speed_min")
	_speed_gain = tuning.num("puff.mega.speed_gain")
	_speed_holding = tuning.num("puff.mega.speed_holding")
	_overflow_charge = tuning.num("puff.gulp.overflow_charge")
	end_jet = tuning.num("puff.mega.end_jet")
	end_multiplier = tuning.num("puff.mega.end_mul")


func is_active() -> bool:
	return meter > 0.0


## How much Mega is left, 1 .. 0.
func share() -> float:
	return meter / full


func start() -> void:
	meter = full
	charge = 0.0
	Events.add(_events, Events.MEGA_START)


func add_overflow() -> void:
	charge = minf(_charge_full, charge + _overflow_charge)


## A full charge waits through a running Mega and starts the next one on the next gulp.
func is_charged() -> bool:
	return charge >= _charge_full and not is_active()


## Holding Puff saves the extra air; letting go spends it fast. Returns true on the step Mega runs out.
func drain(puffing: bool, dt: float) -> bool:
	meter -= dt * (_drain_holding if puffing else _drain_boosting)
	if meter > 0.0:
		return false
	meter = 0.0
	Events.add(_events, Events.MEGA_END)
	return true


## Mega's speed multiplier, above the normal cap while let go.
func speed_multiplier(puffing: bool) -> float:
	if puffing:
		return _speed_holding
	return _speed_min + _speed_gain * share()


func note_boosting(puffing: bool) -> void:
	var boosting: bool = is_active() and not puffing
	if boosting and not _boosting:
		Events.add(_events, Events.MEGA_BOOST)
	_boosting = boosting
