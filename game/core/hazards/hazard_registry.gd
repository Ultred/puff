class_name HazardRegistry
extends RefCounted
## Every hazard kind's class, keyed by its id in data/hazards.json; one line per kind.


static func classes() -> Dictionary[StringName, GDScript]:
	return {
		&"shark": Shark,
		&"moray": Moray,
		&"seabird": Seabird,
		&"tiger": TigerShark,
		&"clam": GiantClam,
		&"net": FishingNet,
		&"jelly": Jellyfish,
	}


static func make(tuning: TuningData, kind: StringName, x: float, group: int, args: Dictionary, field: HazardField,
		rng: RandomNumberGenerator) -> Hazard:
	var found: Dictionary[StringName, GDScript] = classes()
	assert(found.has(kind), "unknown hazard %s" % kind)
	var hazard: Hazard = found[kind].new()
	hazard.setup(tuning, kind, x, group, args, field, rng)
	return hazard


## Kinds that live the whole run instead of being placed (data: "watcher": true).
static func watchers(tuning: TuningData) -> Array[StringName]:
	var out: Array[StringName] = []
	for kind: StringName in classes():
		var path: String = "hazards.kinds.%s.watcher" % kind
		if tuning.has(path) and tuning.flag(path):
			out.append(kind)
	return out
