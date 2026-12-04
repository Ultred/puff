class_name BuriedPearl
extends Pickup
## A pearl under glittering sand (its y is the floor at its x): found by boosting low over it, or a let-go Mega.

var _reach: float
var _above_floor: float
var _jet_min: float


func _configure(tuning: TuningData, path: String) -> void:
	_reach = tuning.num(path + "reach_px")
	_above_floor = tuning.num(path + "above_floor_px")
	_jet_min = tuning.num(path + "jet_min")


func reaches(puff: PuffModel) -> bool:
	var at: Vector2 = puff.centre()
	if absf(position.x - at.x) >= _reach:
		return false
	if at.y <= position.y - puff.size.radius - _above_floor:
		return false
	return puff.boost.jet > _jet_min or (puff.mega.is_active() and not puff.puffing)
