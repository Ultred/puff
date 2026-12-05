class_name Rng
extends RefCounted
## Helpers over a seeded RandomNumberGenerator, so rules never reach for global random.


## The index a roll lands on in a list of weights (one randf() draw), or `fallback` if rounding leaves it past the end.
static func weighted(rng: RandomNumberGenerator, weights: PackedFloat64Array, fallback: int = 0) -> int:
	var total: float = 0.0
	for w: float in weights:
		total += w
	var roll: float = rng.randf() * total
	for i: int in weights.size():
		roll -= weights[i]
		if roll < 0.0:
			return i
	return fallback


static func between(rng: RandomNumberGenerator, low: float, high: float) -> float:
	return lerpf(low, high, rng.randf())
