class_name PickupRegistry
extends RefCounted
## Every pickup kind's class, keyed by its id in data/pickups.json; one line per kind.


static func classes() -> Dictionary[StringName, GDScript]:
	return {
		&"pearl": TouchPickup,
		&"clam_pearl": ClamPearl,
		&"buried_pearl": BuriedPearl,
		&"o2_tank": O2Tank,
		&"shield": BubbleShield,
		&"mega": MegaPowerUp,
	}


static func make(tuning: TuningData, kind: StringName, at: Vector2) -> Pickup:
	var found: Dictionary[StringName, GDScript] = classes()
	assert(found.has(kind), "unknown pickup %s" % kind)
	return found[kind].new(tuning, kind, at)
