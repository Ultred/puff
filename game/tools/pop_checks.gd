class_name PopChecks
extends RefCounted
## The measuring half of the pop test (tools/pop_probe.gd): samples every drawn part of Puff's rig and compares one
## frame with the last against the limits in data/puff_rig.json "pop_test". It collects `flags` and the `worst` change.

const STEP := 1.0 / 60.0
const BALL := "ball"

var flags: Array[String] = []
## Worst change seen per measure, for the report.
var worst: Dictionary = {"move_px": 0.0, "alpha": 0.0, "scale": 0.0, "turn_deg": 0.0, "vertex_px": 0.0}

var _rig: PuffRig
var _data: TuningData
var _cfg: Dictionary
var _bend_check: Dictionary
var _last: Dictionary = {}


func _init(rig: PuffRig, data: TuningData, cfg: Dictionary) -> void:
	_rig = rig
	_data = data
	_cfg = cfg
	_bend_check = data.table("bend.check")


## Takes the first sample, so the next compare() has a frame before it.
func start() -> void:
	_last = sample()


func sample() -> Dictionary:
	var out: Dictionary = {}
	var to_rig: Transform2D = _rig.global_transform.affine_inverse()
	for node: Node in _rig.get_node(^"Squash").find_children("*", "Node2D", true, false):
		if not (node is Sprite2D or node is MeshInstance2D):
			continue
		var sprite := node as Node2D
		var xf: Transform2D = to_rig * sprite.global_transform
		var part: Dictionary = {
			"at": xf.origin, "scale": xf.get_scale().abs(), "alpha": _alpha(sprite), "part": sprite.get(&"texture"),
		}
		if node is Bend and float(part["alpha"]) > 0.02:
			part["verts"] = BendMirror.points(node as Bend, int(_bend_check["every"]))
		out[String(_rig.get_path_to(sprite))] = part
	# The ball of whichever pose shows: where it is, how big and where its nose points.
	var i: int = _rig.poses.index(_rig.pose)
	var shown: Transform2D = to_rig * _rig.poses.sprites[i].global_transform
	out[BALL] = {
		"at": shown.origin, "radius": shown.basis_xform(Vector2(0.0, _rig.poses.radius(i))).length(),
		"heading": shown.basis_xform(_rig.poses.forward(i)).angle(), "r": _rig.motion.r,
	}
	return out


func _alpha(sprite: Node2D) -> float:
	if not sprite.is_visible_in_tree() or sprite.get(&"texture") == null:
		return 0.0
	# The _rig's own tint (Squash: the hurt flicker, glows) is one designed effect over everything, not a part's pop.
	var alpha: float = sprite.self_modulate.a
	var node: Node = sprite
	while node != _rig and node.name != &"Squash":
		alpha *= (node as CanvasItem).modulate.a
		node = node.get_parent()
	return alpha


func compare(now: Dictionary, t: float) -> void:
	var kicked: bool = _rig.motion.kicked
	# The move limit is at full size; Mega's giant Puff is the same body scaled up, so its limit scales with it.
	var move_limit: float = float(_cfg["move_px"]) * maxf(1.0, _rig.motion.r / _data.num("puff.size.radius_max"))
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
		var move: float = (b["at"] as Vector2).distance_to(a["at"]) if visible_both else 0.0
		var alpha: float = absf(float(b["alpha"]) - float(a["alpha"]))
		var grow: Vector2 = (b["scale"] as Vector2) / (a["scale"] as Vector2).max(Vector2.ONE * 1.0e-4) / growth
		var scale: float = maxf(absf(grow.x - 1.0), absf(grow.y - 1.0)) if visible_both else 0.0
		_note(path, t, "move_px", move, move_limit, false)
		_note(path, t, "alpha", alpha, float(_cfg["alpha"]), _rig.swapped() or _rig.played())
		_note(path, t, "scale", scale, float(_cfg["scale"]), kicked)
		if a.has("verts") and b.has("verts"):
			_compare_verts(path, a["verts"], b["verts"], t, move_limit / float(_cfg["move_px"]))
		if a["part"] != b["part"]:
			flags.append("t=%.2f %s: a sprite's picture changed (a pose keeps its own sprite)" % [t, path])
	_last = now


# The ball must not jump, least of all on a swap: the new pose lands where the old one was, as big, facing the same way.
func _compare_ball(a: Dictionary, b: Dictionary, t: float, move_limit: float, kicked: bool, growth: float) -> void:
	if a.is_empty():
		return
	var where: String = BALL + (" (swap to %s)" % _rig.pose if _rig.swapped() else "")
	var grow: float = absf(float(b["radius"]) / maxf(float(a["radius"]), 1.0e-4) / growth - 1.0)
	var turn: float = rad_to_deg(absf(angle_difference(float(a["heading"]), float(b["heading"]))))
	_note(where, t, "move_px", (b["at"] as Vector2).distance_to(a["at"]), move_limit, false)
	_note(where, t, "scale", grow, float(_cfg["scale"]), kicked)
	_note(where, t, "turn_deg", turn, float(_cfg["turn_deg"]), kicked)


# The bend's own motion in game px: the vertices in the pose's pixels, fitted to the shown radius.
func _compare_verts(path: String, a: PackedVector2Array, b: PackedVector2Array, t: float, big: float) -> void:
	var bend: Bend = _rig.get_node(path) as Bend
	var fit: float = _rig.motion.r / bend.radius
	var most: float = 0.0
	for k: int in mini(a.size(), b.size()):
		most = maxf(most, a[k].distance_to(b[k]) * fit)
	_note(path + " (bend)", t, "vertex_px", most, float(_bend_check["vertex_px"]) * big, false)


func _note(path: String, t: float, measure: String, value: float, limit: float, allowed: bool) -> void:
	worst[measure] = maxf(float(worst[measure]), value)
	if value > limit and not allowed:
		flags.append("t=%.2f %s: %s %.3f > %.3f" % [t, path, measure, value, limit])
