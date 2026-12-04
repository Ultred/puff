class_name FaceLook
extends RefCounted
## What Puff's face shows, over whichever size drawing is up: a mood from data/puff_rig.json "face.moods" (the
## highest priority whose motion value is on, each with its own enter and leave levels) and blinks on a seeded,
## natural timer, sometimes doubled. A new mood is put on only on the shut frame of a blink (one is started for it),
## so a face never visibly swaps. A mood may name a cue (gasp bubbles) it fires every so often.

## The eyes and mouth wanted, as names in order of preference (a body shows the first it has); empty = its own.
var eyes: Array = []
var mouth: Array = []
## 0 open, 1 half shut, 2 shut.
var lids: int = 0
## True on a frame the face's pictures changed.
var changed: bool = false
## A mood's cue on the frame it fires, else "".
var cue: String = ""

var _cfg: Dictionary
var _blink: Dictionary
var _moods: Array
var _on: Dictionary = {}
var _mood: int = -1
var _rng := RandomNumberGenerator.new()
var _blink_t: float = -1.0
var _until_blink: float = 0.0
var _doubled: bool = false
var _held_s: float = 0.0
var _until_cue: float = 0.0


func _init(cfg: Dictionary) -> void:
	_cfg = cfg["face"]
	_blink = _cfg["blink"]
	_moods = _cfg["moods"]


## The plain face, the first blink a natural gap away; the seed makes a run's blinks repeat.
func reset() -> void:
	_rng.seed = int(_cfg["seed"])
	_on.clear()
	_mood = -1
	eyes = []
	mouth = []
	lids = 0
	_blink_t = -1.0
	_doubled = false
	_until_blink = _gap(_blink["every_s"])
	_held_s = INF


## dt 0 (a hit-stop) holds the face as it is.
func step(m: PuffMotion, dt: float) -> void:
	changed = false
	cue = ""
	if dt <= 0.0:
		return
	var want: int = _wanted(m)
	_held_s += dt
	_until_blink -= dt
	var mood_due: bool = want != _mood and _held_s >= float(_cfg["mood_hold_s"])
	if _blink_t < 0.0 and (_until_blink <= 0.0 or mood_due):
		_blink_t = 0.0
	if _blink_t >= 0.0:
		_step_blink(want if mood_due else _mood, dt)
	_step_cue(dt)


func _step_blink(want: int, dt: float) -> void:
	_blink_t += dt
	var half: float = float(_blink["half_s"])
	var shut: float = float(_blink["closed_s"])
	var now: int = 1 if _blink_t < half else (2 if _blink_t < half + shut else (1 if _blink_t < half * 2.0 + shut else 0))
	if now == 2 and want != _mood:
		_put_on(want)
	if now == 0:
		_blink_t = -1.0
		_doubled = not _doubled and _rng.randf() < float(_blink["double_chance"])
		_until_blink = float(_blink["double_gap_s"]) if _doubled else _gap(_blink["every_s"])
	if now != lids:
		lids = now
		changed = true


func _put_on(mood: int) -> void:
	_mood = mood
	var entry: Dictionary = _moods[mood] if mood >= 0 else {}
	eyes = entry.get("eyes", [])
	mouth = entry.get("mouth", [])
	_held_s = 0.0
	changed = true
	if entry.has("cue"):
		_until_cue = _gap(entry["cue_every_s"]) * 0.5


func _step_cue(dt: float) -> void:
	if _mood < 0 or not (_moods[_mood] as Dictionary).has("cue"):
		return
	_until_cue -= dt
	if _until_cue <= 0.0:
		cue = _moods[_mood]["cue"]
		_until_cue = _gap(_moods[_mood]["cue_every_s"])


func _wanted(m: PuffMotion) -> int:
	var best: int = -1
	var best_priority: int = -1
	for i: int in _moods.size():
		var mood: Dictionary = _moods[i]
		var value: float = float(m.get(String(mood["when"])))
		var on: bool = value >= float(mood["leave"]) if _on.get(i, false) else value > float(mood["enter"])
		_on[i] = on
		if on and int(mood["priority"]) > best_priority:
			best = i
			best_priority = int(mood["priority"])
	return best


func _gap(span: Array) -> float:
	return _rng.randf_range(float(span[0]), float(span[1]))
