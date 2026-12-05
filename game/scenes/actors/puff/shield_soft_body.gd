class_name ShieldSoftBody
extends RefCounted
## The shield bubble's soft body: a spring on Puff's travel. It stretches the bubble along the way he goes and moves it
## back against it, so it trails him; a turn swings the spring through round and out the other way, then it settles.
## Numbers: data/puff_rig.json "shield.soft".

var _cfg: Dictionary
var _lag_x: Spring
var _lag_y: Spring


func _init(soft: Dictionary) -> void:
	_cfg = soft
	_lag_x = Spring.new(soft["spring"], 0.0)
	_lag_y = Spring.new(soft["spring"], 0.0)


func reset() -> void:
	_lag_x.settle(0.0)
	_lag_y.settle(0.0)


## One step: `travel` is Puff's way through the water (x forward, y down, each about -1 .. 1), `size` the bubble's
## radius. Returns the transform for the bubble's drawings.
func step(travel: Vector2, size: float, dt: float) -> Transform2D:
	var gain := Vector2(float(_cfg["gain"][0]), float(_cfg["gain"][1]))
	var want: Vector2 = (travel * gain).limit_length(float(_cfg["max"]))
	_lag_x.target = want.x
	_lag_y.target = want.y
	_lag_x.step(dt)
	_lag_y.step(dt)
	var lag := Vector2(_lag_x.value, _lag_y.value)
	var axis := Transform2D(lag.angle(), Vector2.ZERO)
	var stretch := Transform2D(0.0, Vector2(1.0 + lag.length(), 1.0 / (1.0 + lag.length())), 0.0, Vector2.ZERO)
	var shape: Transform2D = axis * stretch * axis.affine_inverse()
	shape.origin = -lag * float(_cfg["trail_r"]) * size
	return shape


## The bubble's uneven breath (a scale): two waves at unrelated rates, x a little out of step with y, at time `t`, from
## the shield's data "breath", so it never pulses like a machine.
static func breath(cfg: Dictionary, t: float) -> Vector2:
	var out := Vector2.ONE
	var lag: float = float(cfg["breath_xy_phase"])
	for wave: Dictionary in cfg["breath"]:
		var at: float = TAU * float(wave["hz"]) * t
		out += float(wave["amp"]) * Vector2(sin(at), sin(at + lag))
	return out
