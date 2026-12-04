class_name HazardView
extends ActorView
## Placeholder view of one Hazard; each kind draws its body and its warning (data/placeholders.json "hazards").

var hazard: Hazard:
	get:
		return item as Hazard


func anchor() -> Vector2:
	return Vector2(hazard.x, hazard.y)


func warning() -> bool:
	return hazard.phase == Hazard.Phase.WARN
