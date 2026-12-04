class_name PickupViews
extends RefCounted
## Every pickup kind's view, keyed like PickupRegistry; one line per kind. They differ only by their look in
## data/views.json, so all share PickupView until one needs a handler of its own.


static func classes() -> Dictionary[StringName, GDScript]:
	return {
		&"pearl": PickupView,
		&"clam_pearl": PickupView,
		&"buried_pearl": PickupView,
		&"o2_tank": PickupView,
		&"shield": PickupView,
		&"mega": PickupView,
	}
