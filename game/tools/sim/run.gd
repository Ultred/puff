extends SceneTree
## Plays N seeded runs of the current game/core and game/data with the RunBot at the fixed step, no scene or
## drawing, and prints how far runs go, how they end and what they earn.
## godot --headless --path game -s res://tools/sim/run.gd -- --runs 50 --seed 1

const TuningScript := preload("res://autoload/tuning.gd")


func _init() -> void:
	var args: Dictionary = _args({"runs": 50, "seed": 1})
	var tuning: TuningData = TuningScript.load_all()
	var cap_s: float = tuning.num("bot.sim.max_run_s")
	var metres: Array[float] = []
	var seconds: Array[float] = []
	var pearls: Array[float] = []
	var scores: Array[float] = []
	var megas: Array[float] = []
	var earned: Array[float] = []
	var first_earned: Array[float] = []
	var earned_by_60: int = 0
	var lasted_60: int = 0
	var deaths: Dictionary[String, int] = {}
	for i: int in args["runs"]:
		var result: Dictionary = BotRun.play(tuning, int(args["seed"]) + i, cap_s)
		metres.append(result["metres"])
		seconds.append(result["seconds"])
		pearls.append(result["pearls"])
		scores.append(result["score"])
		megas.append(result["megas"])
		earned.append(result["earned_megas"])
		if result["seconds"] >= 60.0:
			lasted_60 += 1
		if result["first_earned_s"] >= 0.0:
			first_earned.append(result["first_earned_s"])
			if result["first_earned_s"] <= 60.0:
				earned_by_60 += 1
		deaths[result["end"]] = deaths.get(result["end"], 0) + 1
	print("Puff sim: %d runs from seed %d, %d Hz, capped at %d s" % [
		args["runs"], args["seed"], tuning.whole("run.step_hz"), cap_s])
	print(_row("distance m", metres))
	print(_row("run length s", seconds))
	print(_row("pearls", pearls))
	print(_row("score", scores))
	print(_row("megas", megas))
	print(_row("meter megas", earned))
	print(_row("1st meter s", first_earned))
	print("meter Mega by 60 s: %d runs (%d lasted 60 s, %d ever earned one)" % [
		earned_by_60, lasted_60, first_earned.size()])
	print("hit the cap: %d" % deaths.get(BotRun.END_CAP, 0))
	deaths.erase(BotRun.END_CAP)
	var ends: PackedStringArray = []
	for cause: String in deaths:
		ends.append("%s %d" % [cause, deaths[cause]])
	ends.sort()
	print("deaths by: " + ", ".join(ends))
	quit()


func _row(label: String, values: Array[float]) -> String:
	values.sort()
	return "%-13s median %7.1f   p25 %7.1f   p75 %7.1f" % [label, _at(values, 0.5), _at(values, 0.25), _at(values, 0.75)]


## The value at a share of the way through sorted values, between the two nearest.
func _at(sorted: Array[float], share: float) -> float:
	if sorted.is_empty():
		return 0.0
	var pos: float = share * (sorted.size() - 1)
	var low: int = floori(pos)
	return lerpf(sorted[low], sorted[mini(low + 1, sorted.size() - 1)], pos - low)


## --name value pairs after "--", over the given defaults.
func _args(defaults: Dictionary) -> Dictionary:
	var out: Dictionary = defaults.duplicate()
	var given: PackedStringArray = OS.get_cmdline_user_args()
	for i: int in range(0, given.size() - 1):
		var key: String = given[i].trim_prefix("--")
		if given[i].begins_with("--") and out.has(key):
			out[key] = int(given[i + 1])
	return out
