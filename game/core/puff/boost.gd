class_name Boost
extends RefCounted
## The jet from released air and the run speed multiplier it eases toward, under the speed cap.

var jet: float = 0.0
## The speed multiplier in use; it eases toward the wanted one rather than jumping.
var multiplier: float

var _events: Array[Dictionary]
var _shown: bool = false
var _per_air: float
var _per_air_per_flow: float
var _max: float
var _max_per_flow: float
var _decay_puffing: float
var _decay: float
var _chain_kick: float
var _shown_above: float
var _rearm_below: float
var _cap: float
var _cap_per_flow: float
var _ease_up: float
var _ease_down: float


func _init(tuning: TuningData, events: Array[Dictionary]) -> void:
	_events = events
	multiplier = tuning.num("puff.speed.start_mul")
	_per_air = tuning.num("puff.jet.per_air")
	_per_air_per_flow = tuning.num("puff.jet.per_air_per_flow")
	_max = tuning.num("puff.jet.max")
	_max_per_flow = tuning.num("puff.jet.max_per_flow")
	_decay_puffing = tuning.num("puff.jet.decay_puffing_per_s")
	_decay = tuning.num("puff.jet.decay_per_s")
	_chain_kick = tuning.num("puff.jet.chain_kick")
	_shown_above = tuning.num("puff.jet.shown_above")
	_rearm_below = tuning.num("puff.jet.rearm_below")
	_cap = tuning.num("puff.jet.speed_cap")
	_cap_per_flow = tuning.num("puff.jet.speed_cap_per_flow")
	_ease_up = tuning.num("puff.speed.ease_up_per_s")
	_ease_down = tuning.num("puff.speed.ease_down_per_s")


func add_release(released: float, flow_level: int) -> void:
	_raise(released * (_per_air + _per_air_per_flow * flow_level), flow_level)


func add_chain_kick(flow_level: int) -> void:
	_raise(_chain_kick, flow_level)


func decay(puffing: bool, dt: float) -> void:
	jet = maxf(0.0, jet - dt * (_decay_puffing if puffing else _decay))
	if jet > _shown_above and not _shown:
		_shown = true
		Events.add(_events, Events.BOOST, {&"jet": jet})
	elif jet < _rearm_below:
		_shown = false


func speed_cap(flow_level: int) -> float:
	return _cap + _cap_per_flow * flow_level


## The multiplier a normal (not Mega) Puff wants: its size's speed plus the jet, capped.
func target(size_multiplier: float, flow_level: int) -> float:
	return minf(speed_cap(flow_level), size_multiplier + jet)


func ease_toward(wanted: float, dt: float) -> void:
	var rate: float = _ease_up if wanted > multiplier else _ease_down
	multiplier = lerpf(multiplier, wanted, minf(1.0, dt * rate))


## Mega running out hands over to a strong normal boost instead of a sudden stop.
func hand_over(jet_floor: float, multiplier_floor: float) -> void:
	jet = maxf(jet, jet_floor)
	multiplier = maxf(multiplier, multiplier_floor)


func clear_jet() -> void:
	jet = 0.0


func _raise(amount: float, flow_level: int) -> void:
	jet = minf(_max + _max_per_flow * flow_level, jet + amount)
