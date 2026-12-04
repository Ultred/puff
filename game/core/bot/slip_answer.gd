class_name SlipAnswer
extends BotAnswer
## A band across the water (net, jellyfish): shrink in time to slip through, and swim around it when there's room.


func read(hazard: Hazard, puff: PuffModel, field: HazardField, _aim: float) -> BotIntent:
	var band: SlipBand = hazard as SlipBand
	var when: float = eta(hazard, puff)
	var edge: float = puff.size.radius * hazard.num("edge_share") + param("margin_px")
	var room: Vector2 = swim_band(puff, field.floor_at(hazard.x))
	var best: float = NAN
	for y: float in [band.top - edge, band.bottom + edge]:
		if y < room.x or y > room.y or absf(y - puff.swim.y) > maxf(0.0, when) * param("move_px_per_s"):
			continue
		if is_nan(best) or absf(y - puff.swim.y) < absf(best - puff.swim.y):
			best = y
	# Timed from fully puffed, so the start only moves one way.
	var shrink: float = 1.0 - amount_for(_tuning.num("puff.size.small_radius"))
	var shrink_s: float = shrink / _tuning.num("puff.size.deflate_per_s")
	var wanted: BotIntent.Want = BotIntent.Want.SMALL if when < shrink_s + param("lead_s") else BotIntent.Want.NONE
	return BotIntent.new(when, wanted, best)
