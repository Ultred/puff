class_name Flow
extends RefCounted
## FLOW: chained puffs (and the run's own "fast and clean" moments) build levels; the top level starts FEVER.

var level: int = 0
## Seconds before the level drops one.
var timer: float = 0.0
## FEVER seconds left; above 0 FEVER is on.
var fever: float = 0.0
## Level-ups this run, whoever stepped FLOW up; the Mega meter counts them.
var level_ups: int = 0
## The last chain was in the good rhythm (a short puff let go soon after the last release).
var chain_perfect: bool = false

var _events: Array[Dictionary]
var _cooldown: float = 0.0
var _puff_time: float = 0.0
var _was_puffing: bool = false
var _has_released: bool = false
var _last_release: float = 0.0
var _max_level: int
var _chain_puff_max: float
var _chain_gap: float
var _chain_min_size: float
var _perfect_puff: float
var _perfect_gap: float
var _hold: float
var _step_down: float
var _cooldown_s: float
var _fever_level: int
var _fever_s: float
var _flow_bonus: float
var _fever_bonus: float


func _init(tuning: TuningData, events: Array[Dictionary]) -> void:
	_events = events
	_max_level = tuning.whole("puff.flow.max_level")
	_chain_puff_max = tuning.num("puff.flow.chain_puff_max_s")
	_chain_gap = tuning.num("puff.flow.chain_gap_s")
	_chain_min_size = tuning.num("puff.flow.chain_min_size")
	_perfect_puff = tuning.num("puff.flow.perfect_puff_max_s")
	_perfect_gap = tuning.num("puff.flow.perfect_gap_max_s")
	_hold = tuning.num("puff.flow.hold_s")
	_step_down = tuning.num("puff.flow.step_down_s")
	_cooldown_s = tuning.num("puff.flow.cooldown_s")
	_fever_level = tuning.whole("puff.flow.fever_level")
	_fever_s = tuning.num("puff.flow.fever_s")
	_flow_bonus = tuning.num("puff.speed.flow_bonus")
	_fever_bonus = tuning.num("puff.speed.fever_bonus")


func is_fever() -> bool:
	return fever > 0.0


## Watches the puff button; returns true when a release chains onto the last one (a short puff let go soon after).
func track_release(puffing: bool, size_amount: float, mega: bool, now: float, dt: float) -> bool:
	if puffing and not _was_puffing:
		_puff_time = 0.0
	if puffing:
		_puff_time += dt
	var chained: bool = false
	if not puffing and _was_puffing and not mega and size_amount > _chain_min_size:
		if _has_released and now - _last_release < _chain_gap and _puff_time < _chain_puff_max:
			chained = true
			chain_perfect = _puff_time <= _perfect_puff and now - _last_release <= _perfect_gap
			Events.add(_events, Events.CHAIN)
			add()
		_last_release = now
		_has_released = true
	_was_puffing = puffing
	return chained


## One FLOW step up; also what P3's dodges and full sets call.
func add() -> void:
	if _cooldown > 0.0:
		return
	_cooldown = _cooldown_s
	var was: int = level
	level = mini(_max_level, level + 1)
	timer = _hold
	if level <= was:
		return
	level_ups += 1
	Events.add(_events, Events.FLOW_UP, {&"level": level})
	if level >= _fever_level and not is_fever():
		fever = _fever_s
		Events.add(_events, Events.FEVER_START)


func tick(dt: float) -> void:
	_cooldown = maxf(0.0, _cooldown - dt)
	if level > 0:
		timer -= dt
		if timer <= 0.0:
			level -= 1
			timer = _step_down
			Events.add(_events, Events.FLOW_DOWN, {&"level": level})
	if is_fever():
		fever = maxf(0.0, fever - dt)
		if not is_fever():
			Events.add(_events, Events.FEVER_END)


## A hit loses all FLOW and ends FEVER.
func lose() -> void:
	if level > 0:
		Events.add(_events, Events.FLOW_LOST)
	if is_fever():
		Events.add(_events, Events.FEVER_END)
	level = 0
	timer = 0.0
	fever = 0.0


func speed_factor() -> float:
	return 1.0 + _flow_bonus * level + (_fever_bonus if is_fever() else 0.0)
