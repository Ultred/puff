class_name Seabed
extends RefCounted
## The rolling sea floor: a few sine waves around the floor line. Eels, clams, nets and buried pearls sit on it.

var _base: float
var _waves: Array = []


func _init(tuning: TuningData) -> void:
	_base = tuning.num("field.floor_y")
	_waves = tuning.list("generator.seabed")


## The floor's y at a world x.
func at(world_x: float) -> float:
	var y: float = _base
	for wave: Dictionary in _waves:
		y += float(wave["height"]) * sin(world_x * float(wave["per_px"]) + float(wave["phase"]))
	return y
