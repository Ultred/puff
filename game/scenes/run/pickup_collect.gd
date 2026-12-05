class_name PickupCollect
extends Node
## What collecting a pickup does beside its pop, as its look says (data/views.json "pickups.<kind>.collect"): "cue", a
## chime whose pitch climbs with the streak (data/cues.json "ladders"), played when core takes it; "fly", its icon
## flying to the HUD counter, sent when it pops. No hit-stop and no flash: a pearl row would stutter the run.

var _hud: Hud
var _ladders: Dictionary[StringName, StreakLadder] = {}
# Only the small pitch and volume wobble is random, and only to the ear, so it has a seed of its own.
var _wobble := RandomNumberGenerator.new()


func setup(hud: Hud) -> void:
	_hud = hud
	_wobble.seed = 1


## Core took a pickup: its chime, and its place in the counter's queue.
func on_taken(kind: StringName) -> void:
	var path: String = "views.pickups.%s.collect." % kind
	if Tuning.data.has(path + "cue"):
		_chime(StringName(Tuning.data.text(path + "cue")))
	if Tuning.data.has(path + "fly") and Tuning.data.flag(path + "fly"):
		_hud.reserve_pearl()


## A pickup popped at `at` (canvas): its icon flies to the counter.
func on_popped(kind: StringName, at: Vector2) -> void:
	var path: String = "views.pickups.%s.collect.fly" % kind
	if Tuning.data.has(path) and Tuning.data.flag(path):
		_hud.fly_pearl(at)


func _chime(id: StringName) -> void:
	var cfg: Dictionary = Tuning.data.table("cues.ladders.%s" % id)
	if not _ladders.has(id):
		_ladders[id] = StreakLadder.new(float(cfg["gap_s"]), float(cfg["step_semitones"]), int(cfg["max_steps"]))
	var detune: float = _wobble.randf_range(-1.0, 1.0) * float(cfg["jitter_semitones"])
	var loud: float = 1.0 - _wobble.randf() * float(cfg["volume_jitter"])
	Services.audio.cue(id, loud, _ladders[id].next(Time.get_ticks_msec() * 0.001, detune))
