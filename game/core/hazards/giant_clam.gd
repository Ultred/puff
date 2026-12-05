class_name GiantClam
extends Hazard
## Starts closing (creak, a target line to its pearl) when Puff comes near; the gap shrinks to its minimum over 1.6 s.
## Stay small and aim for the middle, or boost through before it shuts; Mega smashes it. Its pearl is a linked pickup.

## The space between the shells now; y is its middle.
var gap: float
var min_gap: float
var closing: bool = false
var smashed: bool = false
## The water's surface and the floor under it, where the view's cage reaches.
var surface_y: float = 0.0
var floor_y: float = 0.0

var _t: float = 0.0
var _shut: bool = false
var _done: bool = false
var _base_min_gap: float = 0.0


func _configure(args: Dictionary, field: HazardField, _rng: RandomNumberGenerator) -> void:
	y = float(args["cy"])
	surface_y = field.surface_y
	floor_y = field.floor_at(x)
	min_gap = float(args.get("min_gap", num("min_gap")))
	_base_min_gap = min_gap
	gap = num("open_gap")


func step(dt: float, puff: PuffModel, field: HazardField) -> void:
	var sx: float = _screen_x(puff)
	var ahead: float = puff.ramp.at(puff.distance) * num("trigger_mul") * num("trigger_boost") + num("trigger_px")
	# It warns by time (in sight or not), but still starts closing at its old distance, so speed doesn't shut it early.
	if phase == Phase.WAIT and sx - puff.puff_x < warn_distance(puff, ahead, 0.0, num("half_width")):
		_warn(field)
	# Hotter runs close it a little tighter, never below what a small Puff fits through.
	if not closing:
		min_gap = maxf(num("heat_min_gap_floor"), _base_min_gap - num("heat_min_gap_cut") * heat(puff))
	if not closing and sx - puff.puff_x < ahead:
		closing = true
		_t = 0.0
		_warn(field)
	if closing:
		_t += dt
		gap = maxf(min_gap, num("open_gap") * (1.0 - _t / num("close_s")))
		if gap <= min_gap and not _shut:
			_shut = true
			_strike(field)
	var inside: bool = not _done and absf(sx - puff.puff_x) < num("half_width")
	if phase != Phase.WAIT and not _done:
		phase = Phase.ACTIVE if inside else Phase.WARN
	if inside:
		_pass_between(puff, field)
	if not _done and sx < puff.puff_x - num("pass_px"):
		_done = true
		_beat(field, &"through")
	if _done:
		phase = Phase.DONE
	_drop_when_behind(puff, field)


func _pass_between(puff: PuffModel, field: HazardField) -> void:
	if puff.mega.is_active():
		_done = true
		smashed = true
		_beat(field, OUTCOME_SMASH)
		return
	var fit: float = puff.size.radius * num("fit_share")
	if puff.swim.y - fit < y - gap * 0.5 or puff.swim.y + fit > y + gap * 0.5:
		_done = true
		smashed = true
		var too_big: bool = puff.size.size_radius() > _tuning.num("puff.size.small_radius") + num("too_big_over")
		_hit(field, {&"too_big": too_big})
