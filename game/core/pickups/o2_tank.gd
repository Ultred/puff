class_name O2Tank
extends TouchPickup
## Power-up: fills O2 to the top.


func _apply(puff: PuffModel) -> void:
	puff.oxygen.refill()
