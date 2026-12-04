class_name ClamPearl
extends Pickup
## The pearl in a giant clam, earned by getting through; the clam calls lose() when it shuts on Puff or is smashed.

var _pass: float


func _configure(tuning: TuningData, path: String) -> void:
	_pass = tuning.num(path + "pass_px")


func reaches(puff: PuffModel) -> bool:
	return puff.centre().x > position.x + _pass
