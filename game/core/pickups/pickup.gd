class_name Pickup
extends RefCounted
## Something Puff takes in a run. Data gives its points, FLOW-raised award and stats; its class says how it is reached.

var kind: StringName
## World position (x includes distance), like the bubbles.
var position: Vector2
var taken: bool = false
## Lost for good (a clam that shut on Puff, a pearl smashed with it); it can't be taken any more.
var lost: bool = false
## The generator pick it came with (a clam's pearl shares its clam's group); 0 when placed on its own.
var link: int = 0

var _points: float = 0.0
var _award: float = 0.0
var _stats: Dictionary = {}


func _init(tuning: TuningData, kind_id: StringName, at: Vector2) -> void:
	kind = kind_id
	position = at
	var path: String = "pickups.kinds.%s." % kind_id
	if tuning.has(path + "points"):
		_points = tuning.num(path + "points")
	if tuning.has(path + "award"):
		_award = tuning.num(path + "award")
	if tuning.has(path + "stats"):
		_stats = tuning.table(path + "stats")
	_configure(tuning, path)


## Takes it when Puff reaches it this step; returns true on the step it is taken.
func try_take(puff: PuffModel, score: Score, stats: RunStats) -> bool:
	if taken or lost or not reaches(puff):
		return false
	taken = true
	score.add(_points + _bonus(puff))
	if _award > 0.0:
		score.award(_award, puff)
	for stat: String in _stats:
		stats.add(StringName(stat), int(_stats[stat]))
	puff.mega.earn_stats(_stats)
	_apply(puff)
	return true


func lose() -> void:
	lost = true


func reaches(_puff: PuffModel) -> bool:
	assert(false, "%s says how it is reached" % kind)
	return false


## Reads the kind's own numbers from data under `path`.
func _configure(_tuning: TuningData, _path: String) -> void:
	pass


## Flat points on top of its own for taking it now (a shield taken while shielded); read before _apply.
func _bonus(_puff: PuffModel) -> float:
	return 0.0


## What taking it does to Puff, beyond points and stats.
func _apply(_puff: PuffModel) -> void:
	pass
