class_name PopProbe
extends RefCounted
## The pop test (R14): drives the real PuffModel and Puff's rig through a scripted run, then a seeded chaos pass,
## and flags any pose sprite whose place, scale or alpha jumps between two 60 Hz frames, and any jump of the ball
## (centre, radius, heading), the swap frame included. A picture may appear or go only on a swap; a fast scale
## change or turn only on a frame a reaction kicked a spring. Scale is measured net of the shown radius, which may
## only ease at the rig's own growth cap (Mega grows fast and that is its own check). Too many swaps a second, or
## two too close, flag. A bent pose is also checked per vertex through BendMirror: its own bending (net of the node's
## transform, which the checks above cover) may move no sampled vertex more than data/bend.json "check.vertex_px".
## A body drawing may appear or go at once only on a swap, a frame of the deflate flipbook (a drawn animation) or a
## whole-body swap's cut. Only Puff's body (under Squash) is checked; the shield bubble's hit and break are effects.

const STEP := 1.0 / 60.0
const RIG := preload("res://scenes/actors/puff/puff_rig.tscn")
const TuningScript := preload("res://autoload/tuning.gd")

var flags: Array[String] = []
## Worst change seen per measure, for the report (both are PopChecks' own, shared).
var worst: Dictionary = {}
var frames: int = 0
## Events and poses the run went through, so a pass can be checked for coverage.
var seen: Dictionary = {}
## When the picture swapped (probe time, s): the scripted run from 0, the chaos pass from 100.
var swaps: Array[float] = []
var rig: PuffRig

var _data: TuningData = TuningScript.load_all()
var _cfg: Dictionary
var _checks: PopChecks
var _model: PuffModel
var _gulps: Array[float] = [10.0, 10.1, 10.2, 10.3]


func run(host: Node) -> Array[String]:
	begin(host)
	for i: int in scripted_frames():
		step(i)
	_chaos()
	_check_swaps()
	rig.queue_free()
	return flags


## The scripted run a frame at a time (tools/swap_shots.gd films it): begin, then step(0 .. scripted_frames() - 1).
func begin(host: Node) -> void:
	_cfg = _data.table("puff_rig.pop_test")
	rig = RIG.instantiate()
	host.add_child(rig)
	_model = PuffModel.new(_data, true)
	rig.start(_model)
	_checks = PopChecks.new(rig, _data, _cfg)
	flags = _checks.flags
	worst = _checks.worst
	_checks.start()


func scripted_frames() -> int:
	return roundi((float(_cfg["seconds"]) + float(_cfg["tail_s"])) / STEP)


func step(i: int) -> void:
	var held: Vector2i = _scripted(i * STEP)
	_frame(held.x == 1, held.y == 1, i * STEP)


## Swaps a second over every frame played.
func swap_rate() -> float:
	return swaps.size() / maxf(frames * STEP, STEP)


# Input and pokes for one time; returns (swim, puff) held.
func _scripted(t: float) -> Vector2i:
	_poke(t, 7.6, func() -> void: _model.hit())
	_poke(t, 8.0, func() -> void: rig.react({Events.KEY_NAME: &"bonk"}))
	_poke(t, 8.5, func() -> void: _model.has_shield = true)
	_poke(t, 9.5, _shield_hit)
	for at: float in _gulps:
		_poke(t, at, _gulp)
	for at: float in [10.6, 10.95, 11.3, 11.65, 12.0]:
		_poke(t, at, func() -> void: _model.flow.add())
	_poke(t, 13.0, func() -> void: _model.start_mega())
	_poke(t, 16.8, _starve)
	if t >= 1.0 and t < 2.5:
		return Vector2i(1, 0)
	if t >= 3.5 and t < 5.0:
		return Vector2i(0, 1)
	if t >= 5.0 and t < 7.5:
		return Vector2i(0, 1 if fmod(t - 5.0, 0.71) < 0.38 else 0)
	if t >= 13.0 and t < 13.4:
		return Vector2i(1, 1)
	if t >= 15.0 and t < 15.6:
		return Vector2i(1, 0)
	return Vector2i.ZERO


func _poke(t: float, at: float, action: Callable) -> void:
	if t <= at and t + STEP > at:
		action.call()


# Past warm-up, so the hit reaches the shield instead of costing O2.
func _shield_hit() -> void:
	_model.warm_up.enabled = false
	_model.hit()


func _gulp() -> void:
	var positions: Array[Vector2] = [_model.centre()]
	_model.gulp_bubbles(positions, PackedFloat32Array([8.0]), STEP)


# The run's warm-up ends and O2 runs out, so the model faints on its own.
func _starve() -> void:
	_model.warm_up.enabled = false
	_model.oxygen.level = 0.0


# Random thumbs and reactions from a fixed seed, on a fresh model; faint and caught are left to the scripted run.
func _chaos() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	_model = PuffModel.new(_data, true)
	rig.start(_model)
	_checks.start()
	var names: Array = (_data.table("puff_rig.reactions") as Dictionary).keys()
	names.erase("faint")
	names.erase("caught")
	var swim: bool = false
	var puff: bool = false
	var next: float = 0.0
	var t: float = 0.0
	while t < float(_cfg["chaos_s"]):
		if t >= next:
			swim = rng.randf() < 0.5
			puff = rng.randf() < 0.5
			if rng.randf() < 0.5:
				rig.react({Events.KEY_NAME: StringName(names[rng.randi_range(0, names.size() - 1)])})
			next = t + rng.randf_range(0.1, 0.6)
		_frame(swim, puff, 100.0 + t)
		t += STEP


func _frame(swim: bool, puff: bool, t: float) -> void:
	_model.step(swim, puff, STEP)
	for event: Dictionary in _model.drain_events():
		seen[String(event[Events.KEY_NAME])] = seen.get(String(event[Events.KEY_NAME]), 0) + 1
		rig.react(event)
	rig.show_puff(_model, swim, STEP)
	if rig.swapped():
		swaps.append(t)
	seen["pose " + rig.pose] = true
	var now: Dictionary = _checks.sample()
	# Blended drawings overlap, so what counts is how much body shows in all.
	var shown: float = now.values().reduce(func(sum: float, part: Dictionary) -> float:
		return sum + float(part.get("alpha", 0.0)), 0.0)
	if shown <= 0.5:
		flags.append("t=%.2f: the rig drew nothing" % t)
	_checks.compare(now, t)
	frames += 1


func _check_swaps() -> void:
	if swap_rate() > float(_cfg["swaps_per_s"]):
		flags.append("%d swaps in %.1f s: %.2f a second > %.2f" % [
			swaps.size(), frames * STEP, swap_rate(), float(_cfg["swaps_per_s"])])
	for i: int in range(1, swaps.size()):
		if swaps[i] - swaps[i - 1] < float(_cfg["swap_gap_s"]) - 0.001:
			flags.append("t=%.2f: a swap %.3f s after the last" % [swaps[i], swaps[i] - swaps[i - 1]])
