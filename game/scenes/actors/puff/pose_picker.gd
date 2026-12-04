class_name PosePicker
extends RefCounted
## Picks the pose Puff should show, from data/puff_rig.json "poses". The base pose is the size stage only, with
## separate enter/leave levels, a debounce and a minimum hold, so a size bobbing at a seam never flips it. Overlays
## (faint, Mega, FEVER) switch on and off once, each with its own enter/leave levels; a reaction's pose holds for
## its time once shown and only a higher priority replaces it. The highest-priority wish wins, else the stage.
## Swimming and sinking are no poses: the rig shows them by tilt and flutter on whatever pose is up. Two drawings
## listed as "similar" never swap from the kept one to the other: the rig shows that state by tint and motion.

var _stages: Array
var _overlays: Array
var _debounce_s: float
var _stage_hold_s: float
var _wait_s: float
var _similar: Dictionary = {}
var _stage: int = 0
var _stage_held_s: float = 0.0
var _want: int = -1
var _want_s: float = 0.0
var _on: Dictionary = {}
var _reaction_pose: String = ""
var _reaction_priority: int = 0
var _reaction_left_s: float = 0.0
var _reaction_wait_s: float = 0.0


func _init(cfg: Dictionary) -> void:
	var rules: Dictionary = cfg["poses"]
	_stages = rules["stages"]
	_overlays = rules["overlays"]
	_debounce_s = float(rules["stage_debounce_s"])
	_stage_hold_s = float(rules["stage_hold_s"])
	_wait_s = float(rules["reaction_wait_s"])
	for pair: Dictionary in rules.get("similar", []):
		_similar["%s>%s" % [pair["keep"], pair["for"]]] = true


## Every pose name the data can ask for, stages first.
static func wanted(cfg: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var rules: Dictionary = cfg["poses"]
	for list: Array in [rules["stages"], rules["overlays"], (cfg["reactions"] as Dictionary).values()]:
		for entry: Dictionary in list:
			var pose: String = entry.get("pose", "")
			if not pose.is_empty() and not out.has(pose):
				out.append(pose)
	return out


## A new run: the stage for size `a` at once, no overlay or reaction.
func reset(a: float) -> void:
	_stage = 0
	for i: int in range(1, _stages.size()):
		if a >= float(_stages[i]["enter"]):
			_stage = i
	_stage_held_s = INF
	_want = -1
	_on.clear()
	_reaction_left_s = 0.0


## A reaction's pose, unless one at least as important is already wanted (so it never re-triggers itself).
func react(reaction: Dictionary) -> void:
	if not reaction.has("pose"):
		return
	var priority: int = int(reaction.get("priority", 0))
	if priority <= _top_overlay() or (_reaction_active() and priority <= _reaction_priority):
		return
	_reaction_pose = reaction["pose"]
	_reaction_priority = priority
	_reaction_left_s = float(reaction["pose_s"])
	_reaction_wait_s = _wait_s


## The pose wanted this frame; `shown` is the one on screen (a reaction's time runs only once it shows).
func pick(m: PuffMotion, poses: PuffPoses, shown: String, dt: float) -> String:
	_step_stage(m.a, dt)
	for overlay: Dictionary in _overlays:
		var value: float = float(m.get(String(overlay["when"])))
		var on: bool = _on.get(overlay["pose"], false)
		_on[overlay["pose"]] = value >= float(overlay["leave"]) if on else value > float(overlay["enter"])
	if _reaction_active():
		if shown == _reaction_pose:
			_reaction_left_s -= dt
		else:
			_reaction_wait_s -= dt
	var best: String = ""
	var best_priority: int = -1
	for overlay: Dictionary in _overlays:
		if _on[overlay["pose"]] and poses.has(overlay["pose"]) and int(overlay["priority"]) > best_priority:
			best = overlay["pose"]
			best_priority = int(overlay["priority"])
	if _reaction_active() and poses.has(_reaction_pose) and _reaction_priority > best_priority:
		best = _reaction_pose
	var out: String = best if not best.is_empty() else _stage_pose(poses)
	return shown if _similar.has("%s>%s" % [shown, out]) else out


## How important showing `pose` is right now (a stage is -1), so a more important pose may cut a hold short.
func rank(pose: String) -> int:
	var out: int = -1
	if _reaction_active() and pose == _reaction_pose:
		out = _reaction_priority
	for overlay: Dictionary in _overlays:
		if overlay["pose"] == pose and _on.get(pose, false):
			out = maxi(out, int(overlay["priority"]))
	return out


func _reaction_active() -> bool:
	return _reaction_left_s > 0.0 and _reaction_wait_s > 0.0


func _top_overlay() -> int:
	var out: int = -1
	for overlay: Dictionary in _overlays:
		if _on.get(overlay["pose"], false):
			out = maxi(out, int(overlay["priority"]))
	return out


# The stage moves only when the size has crossed a seam's enter (up) or leave (down) level, kept wanting it for the
# debounce, and the last stage has shown for the hold.
func _step_stage(a: float, dt: float) -> void:
	var ideal: int = _stage
	while ideal + 1 < _stages.size() and a >= float(_stages[ideal + 1]["enter"]):
		ideal += 1
	while ideal > 0 and a < float(_stages[ideal]["leave"]):
		ideal -= 1
	_stage_held_s += dt
	if ideal == _stage:
		_want = -1
		return
	_want_s = _want_s + dt if ideal == _want else 0.0
	_want = ideal
	if _want_s >= _debounce_s and _stage_held_s >= _stage_hold_s:
		_stage = ideal
		_stage_held_s = 0.0
		_want = -1


# A stage the cut lacks falls back to the nearest smaller one that exists.
func _stage_pose(poses: PuffPoses) -> String:
	for i: int in range(_stage, -1, -1):
		if poses.has(String(_stages[i]["pose"])):
			return _stages[i]["pose"]
	return poses.names[0]
