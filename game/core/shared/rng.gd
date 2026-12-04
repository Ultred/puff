class_name Rng
extends RefCounted
## Helpers over a seeded RandomNumberGenerator, so rules never reach for global random.


static func between(rng: RandomNumberGenerator, low: float, high: float) -> float:
	return lerpf(low, high, rng.randf())
