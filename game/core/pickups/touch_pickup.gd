class_name TouchPickup
extends Pickup
## Taken when Puff's body touches it: trail pearls as they are, and the base of every power-up.

var _touch: float


func _configure(tuning: TuningData, path: String) -> void:
	_touch = tuning.num(path + "touch_px")


func reaches(puff: PuffModel) -> bool:
	return puff.centre().distance_to(position) < puff.size.radius + _touch
