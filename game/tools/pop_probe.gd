class_name PopProbe
extends RefCounted
## The pop test (R14): drives the real PuffModel and Puff's rig through a scripted run, then a seeded chaos pass,
## and flags any pose sprite whose place, scale, alpha or picture jumps between two 60 Hz frames.
## A fast scale change is allowed only on a frame a reaction kicked a spring.

const STEP := 1.0 / 60.0
const RIG := preload("res://scenes/actors/puff/puff_rig.tscn")
const TuningScript := preload("res://autoload/tuning.gd")

var flags: Array[String] = []
## Worst change seen per measure, for the report.
var worst: Dictionary = {"move_px": 0.0, "alpha": 0.0, "scale": 0.0}
var frames: int = 0
## Events and poses the run went through, so a pass can be checked for coverage.
var seen: Dictionary = {}
## When the shown pose changed (probe time, s): the scripted run from 0, the chaos pass from 100.
var swaps: Array[float] = []

var _data: TuningData = TuningScript.load_all()
var _cfg: Dictionary
var _rig: PuffRig
var _model: PuffModel
var _last: Dictionary = {}
var _last_pose: String = ""
var _gulps: Array[float] = [10.0, 10.1, 10.2, 10.3]


func run(host: Node) -> Array[String]:
	_cfg = _data.table("puff_rig.pop_test")
	_rig = RIG.instantiate()
	host.add_child(_rig)
	_model = PuffModel.new(_data, true)
	_rig.start(_model)
	_last = _sample()
	var scripted: int = roundi(float(_cfg["seconds"]) / STEP)
	for i: int in scripted + roundi(float(_cfg["tail_s"]) / STEP):
		var held: Vector2i = _scripted(i * STEP)
		_frame(held.x == 1, held.y == 1, i * STEP)
	_chaos()
	_rig.queue_free()
	return flags


# Input and pokes for one time; returns (swim, puff) held.
func _scripted(t: float) -> Vector2i:
	_poke(t, 7.6, func() -> void: _model.hit())
	_poke(t, 8.0, func() -> void: _rig.react({Events.KEY_NAME: &"bonk"}))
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
	_rig.start(_model)
	_last = _sample()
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
				_rig.react({Events.KEY_NAME: StringName(names[rng.randi_range(0, names.size() - 1)])})
			next = t + rng.randf_range(0.1, 0.6)
		_frame(swim, puff, 100.0 + t)
		t += STEP


func _frame(swim: bool, puff: bool, t: float) -> void:
	_model.step(swim, puff, STEP)
	for event: Dictionary in _model.drain_events():
		seen[String(event[Events.KEY_NAME])] = seen.get(String(event[Events.KEY_NAME]), 0) + 1
		_rig.react(event)
	_rig.show_puff(_model, swim, STEP)
	if _rig.pose != _last_pose:
		swaps.append(t)
	_last_pose = _rig.pose
	seen["pose " + _rig.pose] = true
	var now: Dictionary = _sample()
	if not now.values().any(func(part: Dictionary) -> bool: return float(part["alpha"]) > 0.5):
		flags.append("t=%.2f: the rig drew nothing" % t)
	_compare(now, t)
	_last = now
	frames += 1


func _sample() -> Dictionary:
	var out: Dictionary = {}
	var to_rig: Transform2D = _rig.global_transform.affine_inverse()
	for node: Node in _rig.find_children("*", "Sprite2D", true, false):
		var sprite := node as Sprite2D
		var xf: Transform2D = to_rig * sprite.global_transform
		out[String(_rig.get_path_to(sprite))] = {
			"at": xf.origin, "scale": xf.get_scale().abs(), "alpha": _alpha(sprite), "part": sprite.texture,
		}
	return out


func _alpha(sprite: Sprite2D) -> float:
	if not sprite.is_visible_in_tree() or sprite.texture == null:
		return 0.0
	var alpha: float = sprite.self_modulate.a
	var node: Node = sprite
	while node != _rig:
		alpha *= (node as CanvasItem).modulate.a
		node = node.get_parent()
	return alpha


func _compare(now: Dictionary, t: float) -> void:
	var kicked: bool = _rig.motion.kicked
	# The move limit is at full size; Mega's giant Puff is the same body scaled up, so its limit scales with it.
	var move_limit: float = float(_cfg["move_px"]) * maxf(1.0, _rig.motion.r / _data.num("puff.size.radius_max"))
	for path: String in now:
		var a: Dictionary = _last.get(path, {})
		var b: Dictionary = now[path]
		if a.is_empty() or (float(a["alpha"]) < 0.02 and float(b["alpha"]) < 0.02):
			continue
		var visible_both: bool = float(a["alpha"]) > 0.02 and float(b["alpha"]) > 0.02
		var move: float = (b["at"] as Vector2).distance_to(a["at"]) if visible_both else 0.0
		var alpha: float = absf(float(b["alpha"]) - float(a["alpha"]))
		var grow: Vector2 = (b["scale"] as Vector2) / (a["scale"] as Vector2).max(Vector2.ONE * 1.0e-4)
		var scale: float = maxf(absf(grow.x - 1.0), absf(grow.y - 1.0)) if visible_both else 0.0
		_note(path, t, "move_px", move, move_limit, false)
		_note(path, t, "alpha", alpha, float(_cfg["alpha"]), false)
		_note(path, t, "scale", scale, float(_cfg["scale"]), kicked)
		if a["part"] != b["part"]:
			flags.append("t=%.2f %s: picture swapped instead of cross-fading" % [t, path])


func _note(path: String, t: float, measure: String, value: float, limit: float, allowed: bool) -> void:
	worst[measure] = maxf(float(worst[measure]), value)
	if value > limit and not allowed:
		flags.append("t=%.2f %s: %s %.3f > %.3f" % [t, path, measure, value, limit])
