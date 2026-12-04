class_name PopProbe
extends RefCounted
## The pop test (R14): drives the real PuffModel and Puff's rig through a scripted run, then a seeded chaos pass,
## and flags any pose sprite whose place, scale or alpha jumps between two 60 Hz frames, and any jump of the ball
## (centre, radius, heading), the swap frame included. A picture may appear or go only on a swap; a fast scale
## change or turn only on a frame a reaction kicked a spring. Scale is measured net of the shown radius, which may
## only ease at the rig's own growth cap (Mega grows fast and that is its own check). Too many swaps a second, or
## two too close, flag. A bent pose is also checked per vertex through BendMirror: its own bending (net of the node's
## transform, which the checks above cover) may move no sampled vertex more than data/bend.json "check.vertex_px".
## Face overlays (a "Face" under a pose) may change picture, place or alpha only on a frame the face changed; a body
## drawing may appear or go at once only on a swap or a frame of the deflate flipbook (a drawn animation).

const STEP := 1.0 / 60.0
const RIG := preload("res://scenes/actors/puff/puff_rig.tscn")
const TuningScript := preload("res://autoload/tuning.gd")
const BALL := "ball"

var flags: Array[String] = []
## Worst change seen per measure, for the report.
var worst: Dictionary = {"move_px": 0.0, "alpha": 0.0, "scale": 0.0, "turn_deg": 0.0, "vertex_px": 0.0}
var frames: int = 0
## Events and poses the run went through, so a pass can be checked for coverage.
var seen: Dictionary = {}
## When the picture swapped (probe time, s): the scripted run from 0, the chaos pass from 100.
var swaps: Array[float] = []
var rig: PuffRig

var _data: TuningData = TuningScript.load_all()
var _cfg: Dictionary
var _bend_check: Dictionary = _data.table("bend.check")
var _model: PuffModel
var _last: Dictionary = {}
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
	_last = _sample()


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
	var now: Dictionary = _sample()
	# Blended drawings overlap, so what counts is how much body shows in all.
	var shown: float = now.values().reduce(func(sum: float, part: Dictionary) -> float:
		return sum + float(part.get("alpha", 0.0)), 0.0)
	if shown <= 0.5:
		flags.append("t=%.2f: the rig drew nothing" % t)
	_compare(now, t)
	_last = now
	frames += 1


func _sample() -> Dictionary:
	var out: Dictionary = {}
	var to_rig: Transform2D = rig.global_transform.affine_inverse()
	for node: Node in rig.find_children("*", "Node2D", true, false):
		if not (node is Sprite2D or node is MeshInstance2D):
			continue
		var sprite := node as Node2D
		var xf: Transform2D = to_rig * sprite.global_transform
		var part: Dictionary = {
			"at": xf.origin, "scale": xf.get_scale().abs(), "alpha": _alpha(sprite), "part": sprite.get(&"texture"),
		}
		if node is Bend and float(part["alpha"]) > 0.02:
			part["verts"] = BendMirror.points(node as Bend, int(_bend_check["every"]))
		out[String(rig.get_path_to(sprite))] = part
	# The ball of whichever pose shows: where it is, how big and where its nose points.
	var i: int = rig.poses.index(rig.pose)
	var shown: Transform2D = to_rig * rig.poses.sprites[i].global_transform
	out[BALL] = {
		"at": shown.origin, "radius": shown.basis_xform(Vector2(0.0, rig.poses.radius(i))).length(),
		"heading": shown.basis_xform(rig.poses.forward(i)).angle(), "r": rig.motion.r,
	}
	return out


func _alpha(sprite: Node2D) -> float:
	if not sprite.is_visible_in_tree() or sprite.get(&"texture") == null:
		return 0.0
	# The rig's own tint (Squash: the hurt flicker, glows) is one designed effect over everything, not a part's pop.
	var alpha: float = sprite.self_modulate.a
	var node: Node = sprite
	while node != rig and node.name != &"Squash":
		alpha *= (node as CanvasItem).modulate.a
		node = node.get_parent()
	return alpha


func _compare(now: Dictionary, t: float) -> void:
	var kicked: bool = rig.motion.kicked
	# The move limit is at full size; Mega's giant Puff is the same body scaled up, so its limit scales with it.
	var move_limit: float = float(_cfg["move_px"]) * maxf(1.0, rig.motion.r / _data.num("puff.size.radius_max"))
	var growth: float = 1.0
	if _last.has(BALL):
		var r0: float = float(_last[BALL]["r"])
		growth = float(now[BALL]["r"]) / r0
		var cap: float = minf(_data.num("puff_rig.radius_max_speed"), r0 * _data.num("puff_rig.radius_max_growth")) * STEP
		_note("radius", t, "move_px", absf(float(now[BALL]["r"]) - r0), cap + 1.0e-3, false)
	for path: String in now:
		var a: Dictionary = _last.get(path, {})
		var b: Dictionary = now[path]
		if path == BALL:
			_compare_ball(a, b, t, move_limit, kicked, growth)
			continue
		if a.is_empty() or (float(a["alpha"]) < 0.02 and float(b["alpha"]) < 0.02):
			continue
		var visible_both: bool = float(a["alpha"]) > 0.02 and float(b["alpha"]) > 0.02
		var face_swap: bool = path.contains("/Face/") and rig.face_changed()
		var move: float = (b["at"] as Vector2).distance_to(a["at"]) if visible_both else 0.0
		var alpha: float = absf(float(b["alpha"]) - float(a["alpha"]))
		var grow: Vector2 = (b["scale"] as Vector2) / (a["scale"] as Vector2).max(Vector2.ONE * 1.0e-4) / growth
		var scale: float = maxf(absf(grow.x - 1.0), absf(grow.y - 1.0)) if visible_both else 0.0
		_note(path, t, "move_px", move, move_limit, face_swap)
		_note(path, t, "alpha", alpha, float(_cfg["alpha"]), rig.swapped() or rig.played() or face_swap)
		_note(path, t, "scale", scale, float(_cfg["scale"]), kicked)
		if a.has("verts") and b.has("verts"):
			_compare_verts(path, a["verts"], b["verts"], t, move_limit / float(_cfg["move_px"]))
		if a["part"] != b["part"] and not face_swap:
			flags.append("t=%.2f %s: a sprite's picture changed (a pose keeps its own sprite)" % [t, path])


# The ball must not jump, least of all on a swap: the new pose lands where the old one was, as big, facing the same way.
func _compare_ball(a: Dictionary, b: Dictionary, t: float, move_limit: float, kicked: bool, growth: float) -> void:
	if a.is_empty():
		return
	var where: String = BALL + (" (swap to %s)" % rig.pose if rig.swapped() else "")
	var grow: float = absf(float(b["radius"]) / maxf(float(a["radius"]), 1.0e-4) / growth - 1.0)
	var turn: float = rad_to_deg(absf(angle_difference(float(a["heading"]), float(b["heading"]))))
	_note(where, t, "move_px", (b["at"] as Vector2).distance_to(a["at"]), move_limit, false)
	_note(where, t, "scale", grow, float(_cfg["scale"]), kicked)
	_note(where, t, "turn_deg", turn, float(_cfg["turn_deg"]), kicked)


# The bend's own motion in game px: the vertices in the pose's pixels, fitted to the shown radius.
func _compare_verts(path: String, a: PackedVector2Array, b: PackedVector2Array, t: float, big: float) -> void:
	var bend: Bend = rig.get_node(path) as Bend
	var fit: float = rig.motion.r / bend.radius
	var most: float = 0.0
	for k: int in mini(a.size(), b.size()):
		most = maxf(most, a[k].distance_to(b[k]) * fit)
	_note(path + " (bend)", t, "vertex_px", most, float(_bend_check["vertex_px"]) * big, false)


func _check_swaps() -> void:
	if swap_rate() > float(_cfg["swaps_per_s"]):
		flags.append("%d swaps in %.1f s: %.2f a second > %.2f" % [
			swaps.size(), frames * STEP, swap_rate(), float(_cfg["swaps_per_s"])])
	for i: int in range(1, swaps.size()):
		if swaps[i] - swaps[i - 1] < float(_cfg["swap_gap_s"]) - 0.001:
			flags.append("t=%.2f: a swap %.3f s after the last" % [swaps[i], swaps[i] - swaps[i - 1]])


func _note(path: String, t: float, measure: String, value: float, limit: float, allowed: bool) -> void:
	worst[measure] = maxf(float(worst[measure]), value)
	if value > limit and not allowed:
		flags.append("t=%.2f %s: %s %.3f > %.3f" % [t, path, measure, value, limit])
