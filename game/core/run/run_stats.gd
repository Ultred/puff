class_name RunStats
extends RefCounted
## What Puff did this run, counted by stable id for the game-over card and the records.

const BONKS := &"bonks"
const DODGES := &"dodges"
const ESCAPES := &"escapes"
const PEARLS := &"pearls"
const MEGAS := &"megas"

## Metres swum, from the score's own metre.
var distance_m: int = 0

var _counts: Dictionary[StringName, int] = {BONKS: 0, DODGES: 0, ESCAPES: 0, PEARLS: 0, MEGAS: 0}


func add(stat: StringName, amount: int = 1) -> void:
	assert(_counts.has(stat), "unknown run stat %s" % stat)
	_counts[stat] += amount


func count(stat: StringName) -> int:
	return _counts[stat]


## Hand it the events drained from the model each frame: every Mega start counts, whatever started it.
func read_events(events: Array[Dictionary]) -> void:
	add(MEGAS, Events.count(events, Events.MEGA_START))


func track(puff: PuffModel, score: Score) -> void:
	distance_m = score.metres(puff.distance)


func to_dict() -> Dictionary:
	var out: Dictionary = _counts.duplicate()
	out[&"distance_m"] = distance_m
	return out
