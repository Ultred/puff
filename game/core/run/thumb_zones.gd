class_name ThumbZones
extends RefCounted
## Which thumb a touch belongs to: the left half swims and the right half puffs, mirrored by swap_sides.

enum Side { SWIM, PUFF }


static func side_at(x: float, width: float, swap_sides: bool) -> int:
	var on_left: bool = x < width * 0.5
	if on_left != swap_sides:
		return Side.SWIM
	return Side.PUFF
