class_name GeneratorValues
extends RefCounted
## Reads one value from generator data with the seeded RNG: a number or text as is, [min, max] drawn between,
## {"pick": [...]} one of the list, {"early_until": n, "early": a, "then": b} by the pick's number.


static func resolve(spec: Variant, number: int, rng: RandomNumberGenerator) -> Variant:
	if spec is Array:
		var span: Array = spec
		return Rng.between(rng, float(span[0]), float(span[1]))
	if spec is Dictionary:
		var table: Dictionary = spec
		if table.has("pick"):
			var options: Array = table["pick"]
			return resolve(options[rng.randi_range(0, options.size() - 1)], number, rng)
		if table.has("early_until"):
			var early: bool = number < int(table["early_until"])
			return resolve(table["early"] if early else table["then"], number, rng)
		assert(false, "generator value %s has no pick or early_until" % table)
	if spec is int or spec is float:
		return float(spec)
	return spec


## Every entry of a table resolved, in key order so the same seed draws the same numbers.
static func resolve_all(table: Dictionary, number: int, rng: RandomNumberGenerator) -> Dictionary:
	var out: Dictionary = {}
	for key: String in table:
		out[key] = resolve(table[key], number, rng)
	return out
