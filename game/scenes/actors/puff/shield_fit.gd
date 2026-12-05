class_name ShieldFit
extends RefCounted
## Sizes the Bubble Shield round Puff's whole drawn silhouette, spikes, fins and tail included, inside the rim's outer
## edge as painted (a spike may sit in the translucent tube, never past its outline), plus a small gap. Both are
## measured off the art once, never per frame (assets/cast/shield_fit.json, written by art/sprites/shield_fit.py). As
## he swells the bubble runs ahead of him (a lead on his ball's growth through an underdamped spring) and settles back
## with a little overshoot as he shrinks. The bubble's middle eases to the middle of his outline (small Puff's long
## tail), and the painted ring, wider than tall, is drawn up to "round_max" taller when that fits him snugger (the
## spiky ball). In Mega a cap keeps it round his body and wins over the fit. Numbers: data/puff_rig.json "shield.fit".

const PATH := "res://assets/cast/shield_fit.json"

static var _data: Dictionary = {}
static var _reach: Dictionary = {}

## The size the silhouette needs now with no gap, and the bubble's size (both the ring's radius, logic px).
var need: float = 0.0
var size: float = 0.0
## Where the bubble's middle sits (shield space, logic px) and how much taller than painted it is drawn.
var centre: Vector2 = Vector2.ZERO
## How far his outline reaches from that middle (logic px); Mega's cap is a share of it.
var reach: float = 0.0
var round: float = 1.0

var _cfg: Dictionary
var _spring: Spring
var _rate: float = 0.0
var _radius: float = 0.0
var _sized: bool = false


## Puff's drawn outline in the shield's space: each shown drawing's reach points and how strongly it shows, and his
## ball's radius (its growth is what the bubble leads).
class Silhouette:
	var points: Array[PackedVector2Array] = []
	var weights: PackedFloat32Array = []
	var radius: float = 0.0


func _init(cfg: Dictionary) -> void:
	_cfg = cfg
	_spring = Spring.new(cfg["spring"], 0.0)


func reset() -> void:
	_sized = false
	_rate = 0.0
	_radius = 0.0
	need = 0.0
	size = 0.0
	centre = Vector2.ZERO
	round = 1.0


## The measured drawings: "bins", "puff" (texture -> reach) and "shield" (rim profiles).
static func data() -> Dictionary:
	if _data.is_empty():
		_data = ArtManifest.read(PATH)
	return _data


## A drawing's outline: one point per direction at its paint's farthest reach (texture px from its pivot), grown by
## `margin` (a share, for the bend's fins and tail); empty when the drawing was never measured.
static func reach_points(texture: String, margin: float) -> PackedVector2Array:
	var key: String = "%s@%s" % [texture, margin]
	if _reach.has(key):
		return _reach[key]
	var out := PackedVector2Array()
	var entry: Dictionary = (data()["puff"] as Dictionary).get(texture, {})
	var reach: Array = entry.get("reach", [])
	for i: int in reach.size():
		out.append(Vector2.from_angle(TAU * (float(i) + 0.5) / reach.size()) * float(reach[i]) * (1.0 + margin))
	_reach[key] = out
	return out


## The rim's outer edge per direction (ring radii) of shield drawing `key` ("ring", "speed"), or in-between `index`.
static func rim(key: String, index: int = -1) -> PackedFloat32Array:
	var profile: Variant = data()["shield"][key]
	return PackedFloat32Array(profile[index] if index >= 0 else profile)


## The puff drawings shown now, in the shield's space (`holder` takes a drawing's parent there), `radius` the ball's.
static func silhouette(poses: PuffPoses, holder: Transform2D, margin: float, radius: float) -> Silhouette:
	var out := Silhouette.new()
	out.radius = radius
	for i: int in poses.sprites.size():
		var sprite: Node2D = poses.sprites[i]
		if not sprite.visible or sprite.modulate.a <= 0.0:
			continue
		out.points.append((holder * sprite.transform) * reach_points(poses.texture(i), margin))
		# A drawing half shown or more counts in full; a fainter one by how much it shows.
		out.weights.append(clampf(sprite.modulate.a * 2.0, 0.0, 1.0))
	return out


## The rim's edge (ring radii) toward `angle`, between the profile's bins.
static func edge_at(profile: PackedFloat32Array, angle: float) -> float:
	var n: int = profile.size()
	var at: float = fposmod(angle / TAU * n - 0.5, n)
	var i: int = floori(at)
	return lerpf(profile[i], profile[(i + 1) % n], at - i)


## The least size that keeps every point inside the rim `profile` drawn round `middle` through `shape` (the bubble's
## stretch for a size of 1: the soft body's and the look's, its origin in ring radii). A fading drawing counts by how
## much it shows.
static func size_needed(outline: Silhouette, profile: PackedFloat32Array, shape: Transform2D,
		middle: Vector2 = Vector2.ZERO) -> float:
	var undo: Transform2D = Transform2D(shape.x, shape.y, Vector2.ZERO).affine_inverse()
	var drift: float = (undo * shape.origin).length()
	var needs: PackedFloat32Array = []
	for points: PackedVector2Array in outline.points:
		var most: float = 0.0
		for p: Vector2 in points:
			var w: Vector2 = undo * (p - middle)
			most = maxf(most, w.length() / maxf(edge_at(profile, w.angle()) - drift, 0.05))
		needs.append(most)
	if needs.is_empty():
		return 0.0
	var least: float = Array(needs).min()
	var out: float = least
	for i: int in needs.size():
		out = maxf(out, lerpf(least, needs[i], outline.weights[i]))
	return out


## One step: the bubble's size for Puff's `outline` inside `profile`, drawn with the soft body's `body` and the look's
## `look` stretch; `snap` sizes it at once (no shield up).
func step(outline: Silhouette, profile: PackedFloat32Array, body: Transform2D, look: Vector2, snap: bool,
		dt: float, mega: float = 0.0) -> float:
	var unit: Vector2 = body.origin / size if size > 0.0 else Vector2.ZERO
	var settle: bool = snap or not _sized
	_ease_frame(outline, profile, Transform2D(body.x * look.x, body.y * look.y, unit), 1.0 if settle else dt)
	var shape := Transform2D(body.x * look.x, body.y * look.y * round, unit)
	var now: float = size_needed(outline, profile, shape, centre)
	var gap: float = 1.0 + float(_cfg["gap"])
	if settle:
		_sized = true
		_rate = 0.0
		_spring.settle(now * gap)
	elif dt > 0.0 and _radius > 0.0:
		_rate = lerpf(_rate, (outline.radius / _radius - 1.0) / dt, minf(1.0, dt / float(_cfg["rate_s"])))
	_radius = outline.radius
	need = now
	# Leading his growth (a share a second, capped) keeps the bubble ahead of the spikes; the spring overshoots a little
	# as it settles.
	var lead: float = minf(float(_cfg["lead_s"]) * maxf(0.0, _rate), float(_cfg["lead_max"]))
	_spring.target = need * gap * (1.0 + lead)
	_spring.step(dt)
	var floor_size: float = need * (1.0 + float(_cfg["floor_gap"]))
	if _spring.value < floor_size:
		_spring.value = floor_size
		_spring.velocity = maxf(_spring.velocity, 0.0)
	reach = _reach_of(outline)
	# Mega's bubble stays round his body: the cap wins over the fit, a spike may sit in or past the tube there.
	var cap: float = minf(float(_cfg["mega_cap_r"]) * reach, float(_cfg["mega_cap_px"]))
	size = lerpf(_spring.value, minf(_spring.value, cap), clampf(mega, 0.0, 1.0))
	return size


# The farthest any shown drawing reaches from the bubble's middle, logic px.
func _reach_of(outline: Silhouette) -> float:
	var most: float = 0.0
	for points: PackedVector2Array in outline.points:
		for p: Vector2 in points:
			most = maxf(most, p.distance_to(centre))
	return most


# Eases the middle toward his outline's middle and the roundness toward the snuggest (the least area), over `dt`.
func _ease_frame(outline: Silhouette, profile: PackedFloat32Array, shape: Transform2D, dt: float) -> void:
	if outline.points.is_empty():
		return
	var undo: Transform2D = Transform2D(shape.x, shape.y, Vector2.ZERO).affine_inverse()
	var box := Rect2(undo * outline.points[0][0], Vector2.ZERO)
	for points: PackedVector2Array in outline.points:
		for p: Vector2 in points:
			box = box.expand(undo * p)
	var middle: Vector2 = Transform2D(shape.x, shape.y, Vector2.ZERO) * box.get_center()
	var most: float = float(_cfg["round_max"])
	var best: float = 1.0
	var least: float = INF
	for k: int in 5:
		var tall: float = lerpf(1.0, most, k / 4.0)
		var fits: float = size_needed(outline, profile, Transform2D(shape.x, shape.y * tall, shape.origin), middle)
		if fits * fits * tall < least:
			least = fits * fits * tall
			best = tall
	centre = centre.lerp(middle, minf(1.0, dt / float(_cfg["centre_s"])))
	round = lerpf(round, best, minf(1.0, dt / float(_cfg["round_s"])))
