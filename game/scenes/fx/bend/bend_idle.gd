class_name BendIdle
extends RefCounted
## The part of a BendDrive that keeps a character from looking looped: a small cheek pulse every few seconds at a
## random gap, and slow random drifts (tail rest angle, fin rate, breath depth, bob). Seeded, so a run repeats.
## Numbers: data/bend.json "drive.pulse" and "drive.wander".

## The pulse's shape now, 0 .. 1 .. 0 over its length.
var pulse: float = 0.0
## Drifts, each eased toward a fresh random target: -1 .. 1 times its data amount.
var tail_deg: float = 0.0
var fin_rate: float = 0.0
var breath: float = 0.0
var bob := Vector2.ZERO

var _pulse_cfg: Dictionary
var _wander_cfg: Dictionary
var _rng := RandomNumberGenerator.new()
var _pulse_t: float = -1.0
var _until_pulse: float = 0.0
var _now := PackedFloat32Array([0, 0, 0, 0, 0])
var _aim := PackedFloat32Array([0, 0, 0, 0, 0])
var _until_aim := PackedFloat32Array([0, 0, 0, 0, 0])


func _init(cfg: Dictionary) -> void:
	_pulse_cfg = cfg["pulse"]
	_wander_cfg = cfg["wander"]


func reset(seed_value: int) -> void:
	_rng.seed = seed_value
	_pulse_t = -1.0
	pulse = 0.0
	_until_pulse = _gap(_pulse_cfg["first_s"])
	_now.fill(0.0)
	_aim.fill(0.0)
	for i: int in _until_aim.size():
		_until_aim[i] = _gap(_wander_cfg["every_s"])
	_publish()


## `busy` holds a pulse back (a pose swap is under way); it starts once the swap is done.
func step(busy: bool, dt: float) -> void:
	_until_pulse -= dt
	if _pulse_t < 0.0 and _until_pulse <= 0.0 and not busy:
		_pulse_t = 0.0
		_until_pulse = _gap(_pulse_cfg["every_s"])
	if _pulse_t >= 0.0:
		_pulse_t += dt
		var u: float = _pulse_t / float(_pulse_cfg["s"])
		pulse = sin(PI * u) if u < 1.0 else 0.0
		if u >= 1.0:
			_pulse_t = -1.0
	var ease_k: float = 1.0 - exp(-dt / float(_wander_cfg["ease_s"]))
	for i: int in _now.size():
		_until_aim[i] -= dt
		if _until_aim[i] <= 0.0:
			_aim[i] = _rng.randf_range(-1.0, 1.0)
			_until_aim[i] = _gap(_wander_cfg["every_s"])
		_now[i] += (_aim[i] - _now[i]) * ease_k
	_publish()


func _publish() -> void:
	tail_deg = _now[0] * float(_wander_cfg["tail_deg"])
	fin_rate = _now[1] * float(_wander_cfg["fin_rate"])
	breath = _now[2] * float(_wander_cfg["breath"])
	bob = Vector2(_now[3], _now[4]) * float(_wander_cfg["bob_px"])


func _gap(range_s: Array) -> float:
	return _rng.randf_range(float(range_s[0]), float(range_s[1]))
