class_name PickupViews
extends RefCounted
## Every pickup kind's placeholder view, keyed like PickupRegistry; one line per kind.


static func classes() -> Dictionary[StringName, GDScript]:
	return {
		&"pearl": PearlView,
		&"clam_pearl": ClamPearlView,
		&"buried_pearl": BuriedPearlView,
		&"o2_tank": O2TankView,
		&"shield": BubbleShieldView,
		&"mega": MegaPowerUpView,
	}
