class_name Shark
extends Hazard
## Swims at Puff with a "!" at the screen edge first; a big Puff bonks it away, anything smaller is gulped.

var bonked: bool = false
## Its tumble after a bonk, for the view.
var spin: float = 0.0

var _vx: float = 0.0
var _vy: float = 0.0


func _configure(args: Dictionary, _field: HazardField, _rng: RandomNumberGenerator) -> void:
	y = float(args["y"])


func step(dt: float, puff: PuffModel, field: HazardField) -> void:
	var sx: float = _screen_x(puff)
	if phase == Phase.WAIT and sx <= field.width + num("warn_px"):
		_warn(field)
	if phase == Phase.WARN and sx < puff.puff_x + puff.size.radius - num("front_gap"):
		phase = Phase.ACTIVE
	if phase == Phase.ACTIVE and sx <= puff.puff_x - num("back_px"):
		phase = Phase.DONE
	if phase == Phase.ACTIVE and absf(y - puff.swim.y) <= puff.size.radius + num("reach_y"):
		if puff.is_big():
			_beat(field, &"bonk")
		else:
			_hit(field)
		_knock_away()
	_move(dt, puff)
	if phase != Phase.ACTIVE and phase != Phase.WARN:
		_drop_when_behind(puff, field)
		_drop_when_fallen(field)


func _knock_away() -> void:
	bonked = true
	phase = Phase.DONE
	_vx = num("bonk_vx")
	_vy = num("bonk_vy")


func _move(dt: float, puff: PuffModel) -> void:
	if not bonked:
		x -= num("swim_speed") * dt
		return
	x += (_vx + puff.speed) * dt
	_vy += num("fall_gravity") * dt
	y += _vy * dt
	spin += num("spin_per_s") * dt


## A bonked shark keeps pace with the screen as it tumbles, so it leaves by falling out of the bottom.
func _drop_when_fallen(field: HazardField) -> void:
	if bonked and y > field.seabed.at(x) + field.drop_behind_px:
		phase = Phase.GONE
