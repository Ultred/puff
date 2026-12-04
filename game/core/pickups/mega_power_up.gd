class_name MegaPowerUp
extends TouchPickup
## Power-up: starts Mega Puff at once.


func _apply(puff: PuffModel) -> void:
	puff.start_mega()
