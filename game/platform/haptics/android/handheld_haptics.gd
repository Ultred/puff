extends "res://platform/haptics/haptics.gd"
## Android (and iOS until it gets its own): the engine's handheld vibrate.


func pulse(ms: int) -> void:
	Input.vibrate_handheld(ms)
