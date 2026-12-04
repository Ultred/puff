class_name ClamPearl
extends Pickup
## The pearl in a giant clam, earned by getting through; lost (PickupField.lose_linked) when the clam shuts on Puff
## or is smashed.

# Getting through the clam is what earns it, so it is taken where the clam counts as passed.
const CLAM_PASS := "hazards.kinds.clam.pass_px"

var _pass: float


func _configure(tuning: TuningData, _path: String) -> void:
	_pass = tuning.num(CLAM_PASS)


func reaches(puff: PuffModel) -> bool:
	return puff.centre().x > position.x + _pass
