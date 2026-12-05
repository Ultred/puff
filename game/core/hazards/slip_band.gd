class_name SlipBand
extends Hazard
## A band across the water (top .. bottom) that only a small Puff slips through; Mega smashes it.
## Nets and jellyfish set the band.

var top: float = 0.0
var bottom: float = 0.0
var smashed: bool = false
## Puff has met the band (stung, smashed, or slipping through small) and at what height, for the views to react.
var touched: bool = false
var touch_y: float = 0.0

var _inside: bool = false
var _spent: bool = false


func warn_y() -> float:
	return (top + bottom) * 0.5


func step(_dt: float, puff: PuffModel, field: HazardField) -> void:
	var sx: float = _screen_x(puff)
	var floor_px: float = field.width + num("warn_px") - puff.puff_x
	if phase == Phase.WAIT and sx - puff.puff_x <= warn_distance(puff, floor_px, 0.0, num("reach_x")):
		_warn(field)
	if not _spent:
		_pass(sx, puff, field)
	if _spent or (sx < puff.puff_x - num("reach_x") and phase != Phase.WAIT):
		phase = Phase.DONE
	_drop_when_behind(puff, field)


func _pass(sx: float, puff: PuffModel, field: HazardField) -> void:
	var edge: float = puff.size.radius * num("edge_share")
	var over: bool = puff.swim.y + edge > top and puff.swim.y - edge < bottom
	var reach: float = num("reach_x") + (num("mega_reach_x") if puff.mega.is_active() else 0.0)
	if absf(sx - puff.puff_x) < reach:
		if phase == Phase.WARN and absf(sx - puff.puff_x) < num("reach_x"):
			phase = Phase.ACTIVE
		if over:
			_meet(puff, field)
	elif _inside and sx < puff.puff_x - num("reach_x"):
		_spent = true
		_beat(field, &"slip")


func _meet(puff: PuffModel, field: HazardField) -> void:
	touched = true
	touch_y = puff.swim.y
	if puff.mega.is_active():
		_spent = true
		smashed = true
		_beat(field, OUTCOME_SMASH)
	elif not puff.is_small():
		_spent = true
		_hit(field)
	else:
		_inside = true
