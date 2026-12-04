class_name PickupView
extends ActorView
## Placeholder view of one Pickup: hidden once taken, faded once lost (data/placeholders.json "pickups").

var pickup: Pickup:
	get:
		return item as Pickup


func anchor() -> Vector2:
	return pickup.position


func show_at(scroll: float, width: float) -> void:
	visible = not pickup.taken
	modulate.a = Tuning.data.num("placeholders.lost_alpha") if pickup.lost else 1.0
	super.show_at(scroll, width)
