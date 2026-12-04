class_name PosePicker
extends RefCounted
## Picks a pose that replaces Puff's size-blended body, from data/puff_rig.json "poses": overlays (faint) switch on
## and off once, each with its own enter/leave levels; a reaction's pose (caught) holds for its time once shown and
## only a higher priority replaces it. The highest-priority wish wins; "" means the body (StageBlend) shows.

var _overlays: Array
var _wait_s: float
var _on: Dictionary = {}
var _reaction_pose: String = ""
var _reaction_priority: int = 0
var _reaction_left_s: float = 0.0
var _reaction_wait_s: float = 0.0


func _init(cfg: Dictionary) -> void:
	var rules: Dictionary = cfg["poses"]
	_overlays = rules["overlays"]
	_wait_s = float(rules["reaction_wait_s"])


## Every pose name the overlays and reactions can ask for.
static func wanted(cfg: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for list: Array in [cfg["poses"]["overlays"], (cfg["reactions"] as Dictionary).values()]:
		for entry: Dictionary in list:
			var pose: String = entry.get("pose", "")
			if not pose.is_empty() and not out.has(pose):
				out.append(pose)
	return out


## A new run: no overlay or reaction.
func reset() -> void:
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
	return best


## How important showing `pose` is right now (the body is -1), so a more important pose may cut a hold short.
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
