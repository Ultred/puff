class_name BubbleShield
extends TouchPickup
## Power-up: the next hit that would end the run pops the shield instead (PuffModel.hit).


func _apply(puff: PuffModel) -> void:
	puff.has_shield = true
