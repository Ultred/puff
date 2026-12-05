class_name GeneratorPlacer
extends RefCounted
## Turns a pattern from data/generator.json into hazards (built by HazardRegistry)
## and pickup spawn requests at a world x.

var _tuning: TuningData
var _patterns: Dictionary
var _rng: RandomNumberGenerator
var _combo_ref: float


func _init(tuning: TuningData, rng: RandomNumberGenerator) -> void:
	_tuning = tuning
	_patterns = tuning.table("generator.patterns")
	_rng = rng
	_combo_ref = tuning.num("generator.combo_ref_px_per_s")


## A combo pattern ("one_of") becomes one of its patterns; any other stays itself.
func one_of(pattern: StringName) -> StringName:
	var def: Dictionary = _def(pattern)
	if not def.has("one_of"):
		return pattern
	var options: Array = def["one_of"]
	return StringName(options[_rng.randi_range(0, options.size() - 1)])


func gap_scale(pattern: StringName) -> float:
	return float(_def(pattern).get("gap_scale", 1.0))


func marks(pattern: StringName) -> Array:
	return _def(pattern).get("marks", [])


## How much a pick's own spacing (dx, dx_step, after) widens at `speed`: it is laid out for combo_ref_px_per_s, so
## faster play keeps the same seconds between its hazards.
func stretch(speed: float) -> float:
	return maxf(1.0, speed / _combo_ref)


## Places the pattern for pick `number` (1-based) into the two lists; returns the extra room it needs after it.
## `formation` (from the opening) replaces the pattern's own pickup shape when not empty.
func place(pattern: StringName, x: float, number: int, formation: String, field: HazardField,
		hazards: Array[Hazard], requests: Array[Dictionary], widen: float = 1.0) -> float:
	var def: Dictionary = _def(pattern)
	for spec: Dictionary in def["place"]:
		if spec.has("when_over") and number <= int(spec["when_over"]):
			continue
		_place_one(spec, x, number, formation, field, hazards, requests, widen)
	return float(def.get("after", 0.0)) + float(def.get("after_per_hazard", 0.0)) * hazards.size()


func _place_one(spec: Dictionary, x: float, number: int, formation: String, field: HazardField,
		hazards: Array[Hazard], requests: Array[Dictionary], widen: float) -> void:
	var start: float = x + float(GeneratorValues.resolve(spec.get("dx", 0.0), number, _rng)) * widen
	var count: int = int(GeneratorValues.resolve(spec.get("count", 1), number, _rng))
	var args: Dictionary = GeneratorValues.resolve_all(spec.get("args", {}), number, _rng)
	var members: Array[Dictionary] = _members(spec, count, number)
	for i: int in count:
		var step: float = float(GeneratorValues.resolve(spec.get("dx_step", 0.0), number, _rng))
		var at_x: float = start + i * step * widen
		var member: Dictionary = args.duplicate()
		member.merge(members[i], true)
		if spec.has("hazard"):
			var kind := StringName(spec["hazard"])
			var hazard: Hazard = HazardRegistry.make(_tuning, kind, at_x, number, member, field, _rng)
			hazards.append(hazard)
			requests.append_array(hazard.carried())
		else:
			requests.append(_request(spec, at_x, member, number, formation, field))


## Each member's own values ("each"), drawn again while too close to an earlier member ("apart").
func _members(spec: Dictionary, count: int, number: int) -> Array[Dictionary]:
	var each: Dictionary = spec.get("each", {})
	var apart: Dictionary = spec.get("apart", {})
	var out: Array[Dictionary] = []
	for _i: int in count:
		var member: Dictionary = GeneratorValues.resolve_all(each, number, _rng)
		var draws: int = 1
		while not apart.is_empty() and draws < int(apart["tries"]) and _too_close(member, out, apart):
			member = GeneratorValues.resolve_all(each, number, _rng)
			draws += 1
		out.append(member)
	return out


func _too_close(member: Dictionary, others: Array[Dictionary], apart: Dictionary) -> bool:
	var key: String = apart["key"]
	for other: Dictionary in others:
		if absf(float(other[key]) - float(member[key])) < float(apart["min"]):
			return true
	return false


func _request(spec: Dictionary, x: float, args: Dictionary, number: int, formation: String,
		field: HazardField) -> Dictionary:
	var request: Dictionary = {"kind": String(GeneratorValues.resolve(spec["pickup"], number, _rng)), "x": x}
	for key: String in args:
		if args[key] != null:
			request[key] = args[key]
	if bool(spec.get("on_floor", false)):
		request["y"] = field.floor_at(x)
	if spec.has("formation"):
		request["formation"] = formation if not formation.is_empty() else String(spec["formation"])
	return request


func _def(pattern: StringName) -> Dictionary:
	assert(_patterns.has(String(pattern)), "unknown generator pattern %s" % pattern)
	return _patterns[String(pattern)]
