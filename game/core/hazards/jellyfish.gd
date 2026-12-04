class_name Jellyfish
extends SlipBand
## A jellyfish with long tentacles: dodge around the bell and tentacles, or squeeze past small.


func _configure(args: Dictionary, _field: HazardField, _rng: RandomNumberGenerator) -> void:
	y = float(args["y"])
	top = y - num("bell_px")
	bottom = y + num("tentacles_px")
