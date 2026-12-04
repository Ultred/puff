class_name BotAnswer
extends RefCounted
## How the bot answers one kind of hazard (data/bot.json "answers"); one subclass per answer in RULES.md.

var _tuning: TuningData
var _params: Dictionary


func _init(tuning: TuningData, params: Dictionary) -> void:
	_tuning = tuning
	_params = params


## Whether the bot is dealing with this hazard now: it warns or can hit, or ("on_screen") it is placed and in view.
func relevant(hazard: Hazard, puff: PuffModel, field: HazardField) -> bool:
	if hazard.threatens() or hazard.can_hit():
		return true
	var in_view: bool = hazard.x - puff.distance < field.width and hazard.group > 0
	return bool(_params.get("on_screen", false)) and hazard.phase == Hazard.Phase.WAIT and in_view


## What it asks of the bot this step; `aim` is this encounter's aiming error in px.
func read(_hazard: Hazard, _puff: PuffModel, _field: HazardField, _aim: float) -> BotIntent:
	assert(false, "an answer says what it wants")
	return null


func param(key: String) -> float:
	return float(_params[key])


## Seconds until Puff's middle reaches the hazard's x, with the hazard closing at `approach` px/s.
static func eta(hazard: Hazard, puff: PuffModel, approach: float = 0.0) -> float:
	return (hazard.x - (puff.distance + puff.puff_x)) / maxf(1.0, puff.speed + approach)


## The puff size (0 .. 1) whose radius is `radius`.
func amount_for(radius: float) -> float:
	var low: float = _tuning.num("puff.size.radius_min")
	return clampf((radius - low) / (_tuning.num("puff.size.radius_max") - low), 0.0, 1.0)


## The highest and lowest Puff's middle can go at its current radius (Swim's limits), over the floor at `floor_y`.
func swim_band(puff: PuffModel, floor_y: float) -> Vector2:
	var top: float = _tuning.num("field.surface_y") + _tuning.num("puff.swim.surface_gap") \
		+ puff.size.radius * _tuning.num("puff.swim.surface_radius_share")
	var bottom: float = floor_y - puff.size.radius * _tuning.num("puff.swim.floor_radius_share") \
		- _tuning.num("puff.swim.floor_gap")
	return Vector2(top, bottom)
