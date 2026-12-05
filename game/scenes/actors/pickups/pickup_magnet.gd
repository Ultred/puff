class_name PickupMagnet
extends RefCounted
## The look of a magnet, never its rule: what is taken stays core's call (Pickup.reaches). A pickup Puff comes close
## to shies back a little and holds; once core has taken it, it chases Puff on a curved path, quickening, stretched
## along its way, and arrives as a pop. A pickup Puff only passes just outside its reach settles back. All screen px,
## from data (data/views.json "magnet").

enum Phase { REST, HOP, CHASE, ARRIVED }

var phase: Phase = Phase.REST
## Where it sits from its home spot, and how fast it moves (px/s).
var offset: Vector2 = Vector2.ZERO
var velocity: Vector2 = Vector2.ZERO

var _cfg: Dictionary
var _t: float = 0.0
var _away: Vector2 = Vector2.UP
var _from: Vector2 = Vector2.ZERO
var _side: float
var _screen: Vector2 = Vector2.ZERO
var _seen: bool = false


## `side` (-1 or 1) is which way its path bends.
func _init(cfg: Dictionary, side: float) -> void:
	_cfg = cfg
	_side = side


## One frame. `home` is its screen spot without the magnet, `puff` Puff's centre; `near` whether Puff is within the
## shy distance; `taken` / `lost` are core's say.
func step(dt: float, home: Vector2, puff: Vector2, near: bool, taken: bool, lost: bool) -> void:
	match phase:
		Phase.REST:
			offset *= exp(-dt / float(_cfg["relax_s"]))
			# Taken counts as near: a pearl core took in one step still hops and holds before it chases.
			if (near or taken) and not lost:
				phase = Phase.HOP
				_t = 0.0
				_away = (home - puff).normalized() if home != puff else Vector2.UP
		Phase.HOP:
			_t += dt
			var hop_s: float = float(_cfg["hop_s"])
			offset = _away * float(_cfg["hop_px"]) * (1.0 - pow(1.0 - clampf(_t / hop_s, 0.0, 1.0), 3.0))
			if _t >= hop_s + float(_cfg["hold_s"]):
				if taken:
					_start_chase(home + offset)
				elif lost or not near:
					phase = Phase.REST
		Phase.CHASE:
			_t += dt
			var e: float = _progress() * _progress()
			var bend: Vector2 = (puff - _from).orthogonal().normalized() * float(_cfg["curve_px"]) * _side
			var at: Vector2 = _from.bezier_interpolate(_from + bend, puff + bend, puff, e)
			offset = at - home
			if _progress() >= 1.0:
				phase = Phase.ARRIVED
	var now: Vector2 = home + offset
	velocity = (now - _screen) / dt if dt > 0.0 and _seen else Vector2.ZERO
	_screen = now
	_seen = true


## The scale pop on the way in: 1 until late in the chase, then up to data pop_scale.
func pop_scale() -> float:
	if phase == Phase.ARRIVED:
		return float(_cfg["pop_scale"])
	if phase != Phase.CHASE:
		return 1.0
	return lerpf(1.0, float(_cfg["pop_scale"]), smoothstep(float(_cfg["pop_from"]), 1.0, _progress()))


## The stretch along its way (x is the way it goes), 1 at rest.
func stretch() -> Vector2:
	if phase != Phase.CHASE:
		return Vector2.ONE
	var more: float = minf(float(_cfg["stretch_max"]), velocity.length() / float(_cfg["stretch_speed"]))
	return Vector2(1.0 + more, 1.0 - more * 0.45)


## The turn that points the stretch along its way (never more than a quarter turn: the stretch is the same both ways,
## and the pearl's highlight shouldn't flip).
func turn() -> float:
	if phase != Phase.CHASE:
		return 0.0
	var way: float = velocity.angle()
	return way if absf(way) <= PI * 0.5 else way - signf(way) * PI


func _start_chase(from: Vector2) -> void:
	phase = Phase.CHASE
	_t = 0.0
	_from = from


func _progress() -> float:
	return clampf(_t / float(_cfg["chase_s"]), 0.0, 1.0)
