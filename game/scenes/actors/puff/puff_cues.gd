class_name PuffCues
extends RefCounted
## Effects Puff fires on his own while one of his motion values is up (gasp bubbles while out of air), from
## data/puff_rig.json "cues": each has a motion value with enter and leave levels, the effect trigger it fires and a
## seeded gap between fires, so a run's cues repeat.

## The trigger fired this frame, else "".
var cue: String = ""

var _cfg: Dictionary
var _list: Array
var _rng := RandomNumberGenerator.new()
var _on: Dictionary = {}
var _until: Dictionary = {}


func _init(cfg: Dictionary) -> void:
	_cfg = cfg["cues"]
	_list = _cfg["list"]


func reset() -> void:
	_rng.seed = int(_cfg["seed"])
	_on.clear()
	_until.clear()
	cue = ""


## dt 0 (a hit-stop) fires nothing.
func step(m: PuffMotion, dt: float) -> void:
	cue = ""
	if dt <= 0.0:
		return
	for i: int in _list.size():
		var entry: Dictionary = _list[i]
		var value: float = float(m.get(String(entry["when"])))
		var was: bool = _on.get(i, false)
		var on: bool = value >= float(entry["leave"]) if was else value > float(entry["enter"])
		_on[i] = on
		if not on:
			continue
		# The first fire comes half a gap after the value comes up.
		_until[i] = (_gap(entry) * 0.5 if not was else float(_until[i])) - dt
		if float(_until[i]) <= 0.0 and cue.is_empty():
			cue = String(entry["cue"])
			_until[i] = _gap(entry)


func _gap(entry: Dictionary) -> float:
	var span: Array = entry["every_s"]
	return _rng.randf_range(float(span[0]), float(span[1]))
