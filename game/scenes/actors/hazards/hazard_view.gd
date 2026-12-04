class_name HazardView
extends ActorView
## The view of one Hazard: its cut art and its warning (data/views.json "hazards"); each kind places and moves them.

var hazard: Hazard:
	get:
		return item as Hazard

## Seconds since the hazard last changed phase, for a warning that grows into place.
var phase_t: float = 0.0

var _seen_phase: int = -1


func anchor() -> Vector2:
	return Vector2(hazard.x, hazard.y)


func show_at(scroll: float, width: float) -> void:
	if hazard.phase != _seen_phase:
		_seen_phase = hazard.phase
		phase_t = 0.0
	else:
		phase_t += get_process_delta_time()
	super.show_at(scroll, width)


func warning() -> bool:
	return hazard.phase == Hazard.Phase.WARN
