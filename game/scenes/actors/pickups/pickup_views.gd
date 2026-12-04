class_name PickupViews
extends RefCounted
## Every pickup kind's view, keyed like PickupRegistry; one line per kind. Most differ only by their look in
## data/views.json and share PickupView; the buried pearl's mound has states of its own.


static func classes() -> Dictionary[StringName, GDScript]:
	return {
		&"pearl": PickupView,
		&"clam_pearl": PickupView,
		&"buried_pearl": BuriedPearlView,
		&"o2_tank": PickupView,
		&"shield": PickupView,
		&"mega": PickupView,
	}
