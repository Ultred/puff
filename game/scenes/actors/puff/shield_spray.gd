class_name ShieldSpray
extends Node2D
## Little bubbles peeling off the speed teardrop's front rim (the rim bubble drawings,
## art/approved/sprites/shield_rim_bubble.png): each is born on the front outline as measured off the art
## (assets/cast/shield_fit.json), is swept back with the water, kept outside the bubble so it slides along its body,
## then peels off and fades. More and bigger the faster Puff goes (ShieldRush); a sudden stop, a hit, a bump or a
## puff-up throws one short burst forward off the nose. Seeded, and moved only by the shield's step. Numbers:
## data/puff_rig.json "shield.spray".

## How many bursts and drops since the last reset, and where the last drops were born (ring radii, the bubble's
## middle at 0); tests read them.
var bursts: int = 0
var born: int = 0
var births: Array[Vector2] = []

var _cfg: Dictionary
var _rng := RandomNumberGenerator.new()
var _drops: Array[Drop] = []
var _due: float = 0.0
var _gap: float = 0.0
var _t: float = 0.0


class Drop:
	var sprite: FrameAnim
	## Ring radii from the bubble's middle, its way (radii a second), age and life (s), size (ring radii), frame offset.
	var at: Vector2 = Vector2.ZERO
	var way: Vector2 = Vector2.ZERO
	var age: float = 0.0
	var life: float = 0.0
	var size: float = 0.0
	var frame_at: float = 0.0


func setup(cfg: Dictionary) -> void:
	_cfg = cfg
	for _i: int in int(cfg["pool"]):
		var drop := Drop.new()
		drop.sprite = FrameAnim.of(cfg, Vector2(1.0, 0.0))
		drop.sprite.visible = false
		add_child(drop.sprite)
		_drops.append(drop)
	reset()


func reset() -> void:
	_rng.seed = int(_cfg["seed"])
	bursts = 0
	born = 0
	births.clear()
	_due = 0.0
	_gap = 0.0
	_t = 0.0
	for drop: Drop in _drops:
		drop.age = INF
		drop.sprite.visible = false


## A short burst forward off the nose, when the speed look shows enough and the last burst is a moment ago.
func burst(rush: float, profile: PackedFloat32Array) -> void:
	var cfg: Dictionary = _cfg["burst"]
	if rush < float(cfg["min_rush"]) or _gap > 0.0:
		return
	_gap = float(cfg["gap_s"])
	bursts += 1
	for _i: int in int(cfg["count"]):
		var angle: float = deg_to_rad(_rng.randf_range(-1.0, 1.0) * float(cfg["spread_deg"]))
		var speed: float = float(cfg["speed_r"]) * _rng.randf_range(0.6, 1.0)
		_spawn(profile, angle, Vector2.from_angle(angle) * speed, rush)


## `rim` maps ring radii to the bubble as drawn now, `profile` its rim (ring radii), `size` its radius, `rush` the speed
## look 0..1 (0 makes none, the drops already out play on), `share` how much of the shield shows.
func step(rim: Transform2D, profile: PackedFloat32Array, size: float, rush: float, share: float, dt: float) -> void:
	_t += dt
	_gap = maxf(0.0, _gap - dt)
	_due += float(_cfg["per_s"]) * pow(rush, float(_cfg["power"])) * dt
	while _due >= 1.0:
		_due -= 1.0
		var angle: float = deg_to_rad(_rng.randf_range(-1.0, 1.0) * float(_cfg["spawn_deg"]))
		_spawn(profile, angle, Vector2.ZERO, rush)
	var flow := Vector2(-float(_cfg["flow_r"]), 0.0)
	for drop: Drop in _drops:
		if drop.age >= drop.life:
			drop.sprite.visible = false
			continue
		drop.age += dt
		drop.way = drop.way.move_toward(flow, float(_cfg["drag"]) * dt)
		drop.at += drop.way * dt
		# Pushed out to the outline (plus its lift), so it slides along the body until the body tapers away under it.
		var lift: float = 1.0 + float(_cfg["out_r"]) + float(_cfg["lift_r"]) * drop.age / drop.life
		var edge: float = ShieldFit.edge_at(profile, drop.at.angle()) * lift
		if drop.at.length() < edge:
			drop.at = drop.at.normalized() * edge
		_show(drop, rim, size, share)


func _spawn(profile: PackedFloat32Array, angle: float, way: Vector2, rush: float) -> void:
	var drop: Drop = _free()
	if drop == null:
		return
	drop.at = Vector2.from_angle(angle) * ShieldFit.edge_at(profile, angle) * (1.0 + float(_cfg["out_r"]))
	drop.way = way
	drop.age = 0.0
	drop.life = _span("life_s")
	drop.size = _span("r_share") * lerpf(float(_cfg["grow"][0]), float(_cfg["grow"][1]), rush)
	drop.frame_at = _rng.randf_range(0.0, float(drop.sprite.count()))
	born += 1
	births.append(drop.at)
	if births.size() > _drops.size():
		births.remove_at(0)


func _free() -> Drop:
	for drop: Drop in _drops:
		if drop.age >= drop.life:
			return drop
	return null


# Fades in fast and out over its life, a little smaller as it goes.
func _show(drop: Drop, rim: Transform2D, size: float, share: float) -> void:
	var sprite: FrameAnim = drop.sprite
	var left: float = 1.0 - drop.age / drop.life
	var alpha: float = minf(1.0, drop.age / float(_cfg["fade_in_s"])) * left * float(_cfg["alpha"]) * share
	sprite.show_frame(int(floor(_t * float(_cfg["fps"]) + drop.frame_at)) % sprite.count())
	var wide: float = drop.size * size * lerpf(0.7, 1.0, left) / float(_cfg["ring"])
	sprite.pose(Vector2.ONE * wide, 0.0, rim * drop.at)
	sprite.modulate = Color(1.0, 1.0, 1.0, alpha)
	sprite.visible = alpha > 0.002 and wide > 0.0


func _span(key: String) -> float:
	var span: Array = _cfg[key]
	return _rng.randf_range(float(span[0]), float(span[1]))
