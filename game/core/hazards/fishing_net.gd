class_name FishingNet
extends SlipBand
## A net hanging from the surface to the floor (shrink to slip through), or only the top or bottom part (dodge it).

var variant: StringName


func _configure(args: Dictionary, field: HazardField, rng: RandomNumberGenerator) -> void:
	variant = StringName(args["variant"])
	var spans: Dictionary = _tuning.table(_path + "variants." + variant)
	top = field.surface_y - num("above_surface")
	bottom = field.floor_at(x)
	if spans.has("top"):
		top = Rng.between(rng, float(spans["top"][0]), float(spans["top"][1]))
	if spans.has("bottom"):
		bottom = Rng.between(rng, float(spans["bottom"][0]), float(spans["bottom"][1]))
	y = (top + bottom) * 0.5
