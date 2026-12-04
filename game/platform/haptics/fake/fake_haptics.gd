extends "res://platform/haptics/haptics.gd"
## PC, tests and the sim: no motor, it only remembers each pulse so tests can check them.

var pulses: PackedInt32Array = PackedInt32Array()


func pulse(ms: int) -> void:
	pulses.append(ms)
