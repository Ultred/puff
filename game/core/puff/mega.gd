class_name Mega
extends RefCounted
## Mega Puff: skilled play fills the charge; when it is full, Puff overfills and the meter drains as he blasts on.

## The running Mega, full .. 0; above 0 Puff is giant and smashes everything.
var meter: float = 0.0
## The Mega meter the player earns; a full one starts Mega.
var charge: MegaCharge
var full: float
## What Mega hands over to the normal boost when it runs out.
var end_jet: float
var end_multiplier: float

var _events: Array[Dictionary]
var _boosting: bool = false
var _drain_boosting: float
var _drain_holding: float
var _speed_min: float
var _speed_gain: float
var _speed_holding: float
var _fill: Dictionary
var _fill_per_stat: Dictionary


func _init(tuning: TuningData, events: Array[Dictionary]) -> void:
	_events = events
	full = tuning.num("puff.mega.full")
	charge = MegaCharge.new(tuning)
	_fill = tuning.table("puff.mega.meter.fill")
	_fill_per_stat = tuning.table("puff.mega.meter.fill_per_stat")
	_drain_boosting = tuning.num("puff.mega.drain_boosting_per_s")
	_drain_holding = tuning.num("puff.mega.drain_holding_per_s")
	_speed_min = tuning.num("puff.mega.speed_min")
	_speed_gain = tuning.num("puff.mega.speed_gain")
	_speed_holding = tuning.num("puff.mega.speed_holding")
	end_jet = tuning.num("puff.mega.end_jet")
	end_multiplier = tuning.num("puff.mega.end_mul")


func is_active() -> bool:
	return meter > 0.0


## How much Mega is left, 1 .. 0.
func share() -> float:
	return meter / full


func start() -> void:
	meter = full
	Events.add(_events, Events.MEGA_START)


## Fills the charge by a data/puff.json "fill" source (flow_up, perfect_release, overflow); nothing fills during Mega.
func earn(source: StringName, skilled: bool = true) -> void:
	if not is_active():
		charge.fill(float(_fill[source]), skilled)


## Fills the charge for what beating something counted (dodges, escapes, bonks), by "fill_per_stat".
func earn_stats(stats: Dictionary) -> void:
	for stat: String in stats:
		if _fill_per_stat.has(stat) and not is_active():
			charge.fill(float(_fill_per_stat[stat]) * float(stats[stat]))


## Between Megas the charge leaks when nothing skilled fills it; returns true when it is full and starts a Mega.
func tick_charge(dt: float) -> bool:
	if is_active():
		return false
	charge.leak(dt)
	if not charge.is_full():
		return false
	charge.spend()
	return true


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
