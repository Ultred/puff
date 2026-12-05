class_name GeneratorPicks
extends RefCounted
## Chooses the next pattern after the opening by weight (data/generator.json "picks"): weights change late in a run,
## with low O2, while a kind is out, for a few picks after a marked pattern (a power-up, a tiger), and with the run's
## heat (RunHeat; a pick's "heat_weight" is added at full heat).

var _picks: Array
var _tuning: TuningData
var _late_after: int
var _last_marked: Dictionary[String, int] = {}


func _init(tuning: TuningData) -> void:
	_tuning = tuning
	_picks = tuning.list("generator.picks")
	_late_after = tuning.whole("generator.late_after")


## `placed` is how many picks came before this one.
func choose(placed: int, puff: PuffModel, field: HazardField, rng: RandomNumberGenerator) -> StringName:
	var weights: PackedFloat32Array = PackedFloat32Array()
	var total: float = 0.0
	for pick: Dictionary in _picks:
		var weight: float = _weight(pick, placed, puff, field)
		weights.append(weight)
		total += weight
	var roll: float = rng.randf() * total
	for i: int in _picks.size():
		roll -= weights[i]
		if roll < 0.0:
			return StringName(_picks[i]["pattern"])
	return StringName(_picks[0]["pattern"])


## Remembers the pick number of a pattern's marks, for the "since" cooldowns.
func note(marks: Array, number: int) -> void:
	for mark: String in marks:
		_last_marked[mark] = number


func _weight(pick: Dictionary, placed: int, puff: PuffModel, field: HazardField) -> float:
	var late: bool = placed > _late_after
	if pick.has("none_live") and field.live(StringName(pick["none_live"])) > 0:
		return 0.0
	if pick.has("since"):
		var since: Dictionary = pick["since"]
		if placed - _last_marked.get(String(since["mark"]), 0) <= int(since["over"]):
			return 0.0
	if pick.has("low_o2_below") and puff.oxygen.level < float(pick["low_o2_below"]):
		return float(pick["low_o2_weight"])
	var weight: float = float(pick["weight"])
	if late and pick.has("late_weight"):
		weight = float(pick["late_weight"])
	if late and pick.has("late_per_px"):
		weight += puff.distance * float(pick["late_per_px"])
	if pick.has("heat_weight"):
		weight += RunHeat.at(_tuning, puff.distance) * float(pick["heat_weight"])
	return maxf(0.0, weight)
