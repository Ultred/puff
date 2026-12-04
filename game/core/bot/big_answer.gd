class_name BigAnswer
extends BotAnswer
## Puff up in time to be big when it arrives (shark, seabird) or at least the hazard's bonk size (moray);
## with "over_key", swim above its reach instead when there's time (the moray's lunge height).


func read(hazard: Hazard, puff: PuffModel, _field: HazardField, aim: float) -> BotIntent:
	var approach_key: String = _params.get("approach_key", "")
	var closing: float = hazard.num(approach_key) if not approach_key.is_empty() else 0.0
	var when: float = eta(hazard, puff, closing)
	var over: float = _over_y(hazard) + absf(aim)
	if not is_nan(over) and puff.swim.y - over < maxf(0.0, when) * param("move_px_per_s"):
		return BotIntent.new(when, BotIntent.Want.NONE, over)
	var radius_key: String = _params.get("radius_key", "")
	var needed: float = hazard.num(radius_key) if not radius_key.is_empty() else _tuning.num("puff.size.big_radius")
	# Timed from empty, not from the size now, so the start only moves one way and the thumb doesn't flicker.
	var grow_s: float = amount_for(needed + param("radius_margin")) / _tuning.num("puff.size.inflate_per_s")
	var wanted: BotIntent.Want = BotIntent.Want.BIG if when < grow_s + param("lead_s") else BotIntent.Want.NONE
	return BotIntent.new(when, wanted)


## The height Puff's middle must stay above to clear its reach, or NAN when it has no "over_key".
func _over_y(hazard: Hazard) -> float:
	var over_key: String = _params.get("over_key", "")
	if over_key.is_empty():
		return NAN
	# Sized as a small Puff: going over means letting go, and a Puff still big enough is bonked anyway.
	return hazard.y - hazard.num(over_key) - _tuning.num("puff.size.small_radius") - param("over_margin_px")
