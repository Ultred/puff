class_name ShieldSpeedLook
extends RefCounted
## How the worn shield bubble looks at its speed: the clean ring's looping wobble, the six in-between drawings from
## ring to teardrop (art/approved/sprites/shield_speed_transition.png row 1) picked by the speed blend with each pair of
## neighbours cross-faded, the looping teardrop, and near full speed the bow wave just in front of its nose (row 2).
## Every drawing is fitted so its round front part's radius is the shield's size and its middle sits on Puff, so the
## bubble round him never jumps. The rim's outer edge drawn now (rim_profile) is what the bubble is sized by.
## Numbers: data/puff_rig.json "shield" (ring, to_speed, speed, bow).

## Where the bubble is drawn along ring (-1), the in-betweens (0 .. n-1) and the teardrop (n).
var layer: float = -1.0

var ring: FrameAnim
var teardrop: FrameAnim
var bow: FrameAnim

var _cfg: Dictionary
var _ins: Array[FrameAnim] = []
var _in_ring: Array[float] = []
var _rims: Array[PackedFloat32Array] = []


func _init(cfg: Dictionary, parent: Node2D) -> void:
	_cfg = cfg
	ring = _strip(cfg["ring"], parent)
	teardrop = _strip(cfg["speed"], parent)
	var to_speed: Dictionary = cfg["to_speed"]
	# Two players: the lower neighbour and the upper one drawn over it.
	for _i: int in 2:
		_ins.append(_strip(to_speed, parent))
	var wide: float = float(FrameAnim.anim(String(to_speed["anim"]))["size"][0])
	for radius: Variant in to_speed["radii_px"]:
		_in_ring.append(float(radius) / wide)
	# The rim profiles by layer: ring, each in-between, teardrop.
	_rims.append(ShieldFit.rim("ring"))
	for i: int in _in_ring.size():
		_rims.append(ShieldFit.rim("to_speed", i))
	_rims.append(ShieldFit.rim("speed"))
	bow = FrameAnim.of(cfg["bow"], Vector2(0.0, 1.0))
	bow.visible = false
	parent.add_child(bow)


## Fits `sprite` so its ring's radius is `size` and its ring's middle sits on the origin (`centre`: where the ring's
## middle is from the drawing's pivot, in ring radii), stretched by `stretch`.
static func fit(sprite: ArtSprite, ring_share: float, centre: Vector2, size: float, stretch: Vector2, alpha: float,
		bright: float) -> void:
	sprite.visible = alpha > 0.0
	sprite.pose(stretch * size / ring_share, 0.0, -centre * stretch * size)
	sprite.modulate = Color(bright, bright, bright, alpha)


## The bubble's drawings (the bow wave is separate).
func sprites() -> Array[ArtSprite]:
	return [ring, teardrop, _ins[0], _ins[1]]


## The rim's outer edge per direction (ring radii) as drawn at `blend`: while two drawings cross-fade, the nearer
## edge of the two, each counting by how much it shows, so the bubble never lets a spike through either.
func rim_profile(blend: float) -> PackedFloat32Array:
	var split: Vector3 = _split(blend)
	var low: int = int(split.x)
	var a: PackedFloat32Array = _rims[low + 1]
	if low + 2 >= _rims.size():
		return a
	var b: PackedFloat32Array = _rims[low + 2]
	var out := PackedFloat32Array()
	out.resize(a.size())
	for i: int in a.size():
		var top: float = maxf(a[i], b[i])
		out[i] = minf(lerpf(top, a[i], split.y), lerpf(top, b[i], split.z))
	return out


func advance(dt: float) -> void:
	ring.advance(dt)
	teardrop.advance(dt)
	bow.advance(dt)


func hide() -> void:
	for sprite: ArtSprite in sprites():
		sprite.visible = false
	bow.visible = false


## `blend` 0 ring .. 1 teardrop, `bow_amount` 0..1 the bow wave, `clock` the shield's own time (its jitter), `light`
## the bubble's own drawings' share of `alpha` (Mega's lighter bubble; the bow wave keeps all of it).
func show(size: float, stretch: Vector2, alpha: float, bright: float, blend: float, bow_amount: float,
		clock: float, light: float = 1.0) -> void:
	hide()
	var split: Vector3 = _split(blend)
	var low: int = int(split.x)
	_draw_layer(low, 0, size, stretch, alpha * light * split.y, bright)
	if low < _ins[0].count():
		_draw_layer(low + 1, 1, size, stretch, alpha * light * split.z, bright)
	_show_bow(size, stretch, alpha * bow_amount, bow_amount, clock)


# Where `blend` sits: the lower layer (x) and how much it and the next one show (y, z).
func _split(blend: float) -> Vector3:
	layer = lerpf(-1.0, float(_ins[0].count()), blend)
	var low: int = floori(layer)
	var w: float = float(_cfg["to_speed"]["fade_share"])
	var f: float = smoothstep(0.5 - w, 0.5 + w, layer - float(low))
	return Vector3(low, minf(1.0, 2.0 * (1.0 - f)), minf(1.0, 2.0 * f))


# Layer -1 is the ring loop, `count` the teardrop loop, between them the in-between drawing on player `slot`.
func _draw_layer(index: int, slot: int, size: float, stretch: Vector2, alpha: float, bright: float) -> void:
	if alpha <= 0.0:
		return
	var count: int = _ins[0].count()
	if index < 0 or index >= count:
		var look: Dictionary = _cfg["ring"] if index < 0 else _cfg["speed"]
		fit(ring if index < 0 else teardrop, float(look["ring"]), _vec(look["centre"]), size, stretch, alpha, bright)
		return
	var player: FrameAnim = _ins[slot]
	player.show_frame(index)
	fit(player, _in_ring[index], _vec(_cfg["to_speed"]["centre"]), size, stretch, alpha, bright)


# The bow wave hugs the teardrop's nose, grows in with `amount` and jitters a little forward and back.
func _show_bow(size: float, stretch: Vector2, alpha: float, amount: float, clock: float) -> void:
	if alpha <= 0.01:
		return
	var look: Dictionary = _cfg["bow"]
	var hz: float = float(look["jitter_hz"])
	var jitter: float = float(look["jitter_r"]) * (sin(TAU * hz * clock) + 0.5 * sin(TAU * hz * 2.3 * clock)) / 1.5
	var grow: float = lerpf(float(look["scale_from"]), 1.0, amount)
	bow.visible = true
	bow.pose(Vector2.ONE * float(look["height_r"]) * size * grow, 0.0,
		Vector2((float(look["front_r"]) + jitter) * size * stretch.x, 0.0))
	bow.modulate = Color(1.0, 1.0, 1.0, alpha * float(look["alpha"]))


func _strip(look: Dictionary, parent: Node2D) -> FrameAnim:
	var sprite: FrameAnim = FrameAnim.of(look, Vector2(1.0, 0.0))
	sprite.visible = false
	parent.add_child(sprite)
	return sprite


static func _vec(values: Array) -> Vector2:
	return Vector2(float(values[0]), float(values[1]))
