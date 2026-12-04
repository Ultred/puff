class_name Opening
extends RefCounted
## The scripted start of every run (the tutorial): one pattern per pick in order, from data/opening.json, then random.

var _script: Array = []


func _init(tuning: TuningData) -> void:
	_script = tuning.list("opening.script")


func size() -> int:
	return _script.size()


func covers(pick_index: int) -> bool:
	return pick_index < _script.size()


func pattern(pick_index: int) -> StringName:
	return StringName(_item(pick_index)["pattern"])


## The pickup shape this item asks for, or "" to keep the pattern's own.
func formation(pick_index: int) -> String:
	return String(_item(pick_index).get("formation", ""))


func _item(pick_index: int) -> Dictionary:
	assert(covers(pick_index), "the opening has no item %d" % pick_index)
	return _script[pick_index]
