class_name HazardViews
extends RefCounted
## Every hazard kind's placeholder view, keyed like HazardRegistry; one line per kind.


static func classes() -> Dictionary[StringName, GDScript]:
	return {
		&"shark": SharkView,
		&"moray": MorayView,
		&"seabird": SeabirdView,
		&"tiger": TigerSharkView,
		&"clam": GiantClamView,
		&"net": FishingNetView,
		&"jelly": JellyfishView,
	}
