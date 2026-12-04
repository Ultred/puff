class_name PosePicker
extends RefCounted
## Picks Puff's pose from data/puff_rig.json "poses": a size stage (small, half, full) with hysteresis, overridden by
## the first state rule whose motion value is above its bar, or by a reaction's pose while it lasts.
## A rule: {pose, when (a PuffMotion value, or "reaction"), above, a_min, a_max}. Poses the cut lacks are skipped.

var _stages: Array
var _band: float
var _states: Array
var _stage: String = ""
var _reaction_pose: String = ""
var _reaction_s: float = 0.0
var _reaction_priority: int = 0


func _init(cfg: Dictionary) -> void:
	var rules: Dictionary = cfg["poses"]
	_stages = rules["stages"]
	_band = float(rules["stage_hysteresis"])
	_states = rules["states"]


## Every pose name the data can ask for, stages first.
static func wanted(cfg: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var rules: Dictionary = cfg["poses"]
	for stage: Array in rules["stages"]:
		out.append(String(stage[0]))
	for rule: Dictionary in rules["states"]:
		if rule.has("pose") and not out.has(String(rule["pose"])):
			out.append(String(rule["pose"]))
	var reactions: Dictionary = cfg["reactions"]
	for name: String in reactions:
		var pose: String = (reactions[name] as Dictionary).get("pose", "")
		if not pose.is_empty() and not out.has(pose):
			out.append(pose)
	return out


func reset() -> void:
	_stage = ""
	_reaction_s = 0.0
	_reaction_priority = 0


## A reaction's pose holds for its time unless a higher-priority one is showing.
func react(reaction: Dictionary) -> void:
	if not reaction.has("pose"):
		return
	var priority: int = int(reaction.get("priority", 0))
	if _reaction_s > 0.0 and priority < _reaction_priority:
		return
	_reaction_pose = reaction["pose"]
	_reaction_s = float(reaction["pose_s"])
	_reaction_priority = priority


func pick(m: PuffMotion, poses: PuffPoses, dt: float) -> String:
	_reaction_s = maxf(0.0, _reaction_s - dt)
	for rule: Dictionary in _states:
		var when: String = rule["when"]
		if when == "reaction":
			if _reaction_s > 0.0 and poses.has(_reaction_pose):
				return _reaction_pose
			continue
		var pose: String = rule["pose"]
		var fits: bool = m.a >= float(rule.get("a_min", 0.0)) and m.a <= float(rule.get("a_max", 1.0))
		if poses.has(pose) and fits and float(m.get(when)) > float(rule["above"]):
			return pose
	return _stage_pose(m.a, poses)


# The stage for the size, kept until the size leaves its band by the hysteresis; a stage the cut lacks falls back
# to the nearest smaller one that exists.
func _stage_pose(a: float, poses: PuffPoses) -> String:
	var ideal: int = 0
	var current: int = -1
	for i: int in _stages.size():
		if a >= float(_stages[i][1]):
			ideal = i
		if _stages[i][0] == _stage:
			current = i
	if current >= 0:
		var high: float = float(_stages[current + 1][1]) + _band if current + 1 < _stages.size() else INF
		if a >= float(_stages[current][1]) - _band and a < high:
			ideal = current
	_stage = _stages[ideal][0]
	for i: int in range(ideal, -1, -1):
		if poses.has(String(_stages[i][0])):
			return _stages[i][0]
	return poses.names[0]
