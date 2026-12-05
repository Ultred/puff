class_name RunHeat
extends RefCounted
## How far a run is into its difficulty ramp, 0 .. 1, by distance (data/generator.json "heat"): 0 through the opening,
## rising evenly to 1 over heat.over_px. The generator and the hazards read the same value.


static func at(tuning: TuningData, distance: float) -> float:
	var from: float = tuning.num("generator.heat.from_px")
	return clampf((distance - from) / tuning.num("generator.heat.over_px"), 0.0, 1.0)


## A number that moves from `cold` to `hot` with the heat.
static func lerp_by(tuning: TuningData, distance: float, cold: float, hot: float) -> float:
	return lerpf(cold, hot, at(tuning, distance))
