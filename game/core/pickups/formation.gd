class_name Formation
extends RefCounted
## Named shapes (data/formations.json) for bubble sets and pearl trails, placed in the swim band by the seeded RNG.

## Asks make() to pick a shape by weight instead of naming one.
const PICK := &"pick"

var _rng: RandomNumberGenerator
var _shapes: Dictionary
var _top: float
var _bottom: float
var _last: StringName = &""
var _builders: Dictionary[String, Callable] = {}


func _init(tuning: TuningData, rng: RandomNumberGenerator) -> void:
	_rng = rng
	_builders = {"path": _path, "polar": _polar, "points": _points}
	_shapes = tuning.table("formations.shapes")
	_top = tuning.num("formations.band.top_px")
	_bottom = tuning.num("formations.band.bottom_px")


func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: String in _shapes:
		out.append(StringName(id))
	return out


## The shape make() used last.
func last() -> StringName:
	return _last


## A shape by weight, never the one made last.
func pick() -> StringName:
	var total: float = 0.0
	for id: String in _shapes:
		if StringName(id) != _last:
			total += float(_shapes[id]["weight"])
	var roll: float = _rng.randf() * total
	var chosen: StringName = &""
	for id: String in _shapes:
		if StringName(id) == _last:
			continue
		chosen = StringName(id)
		roll -= float(_shapes[id]["weight"])
		if roll < 0.0:
			break
	return chosen


## World points of a shape (or PICK) starting at x; centred on y_hint when it fits, else anywhere in the band.
func make(id: StringName, x: float, y_hint: float = NAN) -> Array[Vector2]:
	if id == PICK:
		id = pick()
	assert(_shapes.has(String(id)), "unknown formation %s" % id)
	_last = id
	var def: Dictionary = _shapes[String(id)]
	var scale: float = _draw(def, "scale", 1.0)
	var local: Array[Vector2] = _builders[String(def["shape"])].call(def, scale)
	_turn(local, def)
	return _place(local, x, y_hint)


func _path(def: Dictionary, scale: float) -> Array[Vector2]:
	var count: int = roundi(_draw(def, "count", 1.0))
	var spacing: float = _draw(def, "spacing_px", 0.0)
	var x_step: float = spacing * _draw(def, "x_share", 1.0)
	var rise: float = _draw(def, "rise_px", 0.0) * scale
	var arc: float = _draw(def, "arc_px", 0.0) * scale
	var vee: float = _draw(def, "vee_px", 0.0) * scale
	var wave: float = _draw(def, "wave_px", 0.0) * scale
	var wave_cycles: float = _draw(def, "wave_cycles", 0.0)
	var zigzag: float = _draw(def, "zigzag_px", 0.0) * scale
	var zigzag_cycles: float = _draw(def, "zigzag_cycles", 0.0)
	var steps: int = roundi(_draw(def, "steps", 1.0))
	var step_px: float = _draw(def, "step_px", 0.0) * scale
	var rows: int = roundi(_draw(def, "rows", 1.0))
	var row_gap: float = _draw(def, "row_gap_px", 0.0)
	var jitter: float = _draw(def, "jitter_px", 0.0)
	var jitter_x: float = _draw(def, "jitter_x_px", 0.0)
	var out: Array[Vector2] = []
	for row: int in rows:
		for i: int in count:
			var t: float = float(i) / maxf(1.0, count - 1.0)
			var y: float = -rise * t - arc * sin(PI * t) + vee * (1.0 - absf(2.0 * t - 1.0))
			y += wave * sin(TAU * wave_cycles * t) + zigzag * _triangle(zigzag_cycles * t)
			y -= step_px * mini(floori(t * steps), steps - 1)
			var at := Vector2(i * x_step + row * spacing * 0.5, y + row * row_gap)
			at += Vector2(Rng.between(_rng, -jitter_x, jitter_x), Rng.between(_rng, -jitter, jitter))
			out.append(at)
	return out


func _polar(def: Dictionary, scale: float) -> Array[Vector2]:
	var count: int = roundi(_draw(def, "count", 1.0))
	var radius: float = _draw(def, "radius_px", 0.0) * scale
	var turns: float = _draw(def, "turns", 1.0)
	var start_share: float = _draw(def, "start_share", 1.0)
	var span: float = count if bool(def.get("closed", false)) else maxf(1.0, count - 1.0)
	var out: Array[Vector2] = []
	for i: int in count:
		var t: float = i / span
		var r: float = radius * lerpf(start_share, 1.0, t)
		out.append(Vector2.from_angle(TAU * turns * t) * r)
	return out


func _points(def: Dictionary, scale: float) -> Array[Vector2]:
	var size: float = _draw(def, "size_px", 0.0) * scale
	var out: Array[Vector2] = []
	for p: Array in def["points"]:
		out.append(Vector2(float(p[0]), float(p[1])) * size)
	return out


## A random mirror (left-right) or flip (up-down) where the shape allows it.
func _turn(local: Array[Vector2], def: Dictionary) -> void:
	var mirror: bool = bool(def.get("mirror", false)) and _rng.randf() < 0.5
	var flip: bool = bool(def.get("flip", false)) and _rng.randf() < 0.5
	for i: int in local.size():
		local[i] = Vector2(-local[i].x if mirror else local[i].x, -local[i].y if flip else local[i].y)


## Starts the shape at x, squeezes it to the band's height if taller, and keeps every point inside the band.
func _place(local: Array[Vector2], x: float, y_hint: float) -> Array[Vector2]:
	var low: Vector2 = Vector2(INF, INF)
	var high: Vector2 = Vector2(-INF, -INF)
	for p: Vector2 in local:
		low = low.min(p)
		high = high.max(p)
	var middle: float = (low.y + high.y) * 0.5
	var squeeze: float = minf(1.0, (_bottom - _top) / maxf(1.0, high.y - low.y))
	var half: float = (high.y - low.y) * 0.5 * squeeze
	var centre: float = Rng.between(_rng, _top + half, _bottom - half)
	if not is_nan(y_hint):
		centre = clampf(y_hint, _top + half, _bottom - half)
	var out: Array[Vector2] = []
	for p: Vector2 in local:
		out.append(Vector2(x + p.x - low.x, centre + (p.y - middle) * squeeze))
	return out


## A number from the shape's data: a fixed value or a [min, max] range drawn with the seeded RNG.
func _draw(def: Dictionary, key: String, fallback: float) -> float:
	if not def.has(key):
		return fallback
	var value: Variant = def[key]
	if value is Array:
		return Rng.between(_rng, float(value[0]), float(value[1]))
	return float(value)


static func _triangle(u: float) -> float:
	return 1.0 - 4.0 * absf(fposmod(u + 0.25, 1.0) - 0.5)
