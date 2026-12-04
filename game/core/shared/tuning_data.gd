class_name TuningData
extends RefCounted
## Every number and string the rules read, from game/data/*.json keyed by file name: num("puff.radius_min").

var _data: Dictionary


func _init(data: Dictionary) -> void:
	_data = data


func num(path: String) -> float:
	var value: Variant = _find(path)
	assert(value is float or value is int, "tuning %s is not a number" % path)
	return float(value)


func whole(path: String) -> int:
	return int(num(path))


func flag(path: String) -> bool:
	var value: Variant = _find(path)
	assert(value is bool, "tuning %s is not true/false" % path)
	return value


func text(path: String) -> String:
	var value: Variant = _find(path)
	assert(value is String, "tuning %s is not text" % path)
	return value


func table(path: String) -> Dictionary:
	var value: Variant = _find(path)
	assert(value is Dictionary, "tuning %s is not a table" % path)
	return value


func list(path: String) -> Array:
	var value: Variant = _find(path)
	assert(value is Array, "tuning %s is not a list" % path)
	return value


func has(path: String) -> bool:
	return _find(path, false) != null


func _find(path: String, required: bool = true) -> Variant:
	var node: Variant = _data
	for key: String in path.split("."):
		if not (node is Dictionary and (node as Dictionary).has(key)):
			assert(not required, "tuning %s is missing" % path)
			return null
		node = (node as Dictionary)[key]
	return node
