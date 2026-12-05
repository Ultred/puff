class_name BubbleShield
extends TouchPickup
## Power-up: the next hit that would end the run pops the shield instead (PuffModel.hit). One taken while shielded
## refreshes it and pays data "bonus_points".

var _bonus_points: float = 0.0


func _configure(tuning: TuningData, path: String) -> void:
	super._configure(tuning, path)
	_bonus_points = tuning.num(path + "bonus_points")


func _bonus(puff: PuffModel) -> float:
	return _bonus_points if puff.has_shield else 0.0


func _apply(puff: PuffModel) -> void:
	puff.take_shield()
