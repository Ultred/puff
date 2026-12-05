class_name TigerShark
extends Hazard
## Comes from behind after a warning and chases faster than the base speed:
## only boosting gets away, puffing won't scare it.
## It gives up after a while (data give_up_s); a Mega Puff bonks it.

enum State { WAITING, WARNING, CHASING, LEAVING }

## Its x on screen (it lives behind Puff, so screen space is its home), for the view.
var screen_x: float = 0.0

var _state: State = State.WAITING
var _t: float = 0.0
var _warn_left: float = 0.0


func step(dt: float, puff: PuffModel, field: HazardField) -> void:
	if _state == State.WAITING:
		_wait(puff, field)
		return
	_t += dt
	if _state == State.WARNING:
		_warn_left -= dt
		y = puff.swim.y
		if _warn_left <= 0.0:
			_state = State.CHASING
			phase = Phase.ACTIVE
			_strike(field)
	elif _state == State.CHASING:
		_chase(dt, puff, field)
	else:
		screen_x -= num("leave_speed") * dt
		if screen_x < num("gone_x"):
			phase = Phase.GONE
	x = puff.distance + screen_x


## Its marker waits for the screen to reach it, for any other tiger to leave, and for room under the encounter cap.
func _wait(puff: PuffModel, field: HazardField) -> void:
	_drop_when_behind(puff, field)
	if phase == Phase.GONE or _screen_x(puff) >= field.width + num("trigger_px") or field.live(kind, self) > 0:
		return
	# A chase runs for seconds, so it only starts when what is already placed ahead leaves it room.
	if not field.has_room(puff, field.planned_ahead(puff), self):
		return
	screen_x = num("start_x")
	x = puff.distance + screen_x
	y = puff.swim.y
	_t = 0.0
	_warn_left = num("warn_s")
	_state = State.WARNING
	_warn(field)


func _chase(dt: float, puff: PuffModel, field: HazardField) -> void:
	var chase: float = num("chase_mul") + num("heat_chase_mul") * heat(puff)
	screen_x += (puff.ramp.at(puff.distance) * chase - puff.speed) * dt
	y = lerpf(y, puff.swim.y, minf(1.0, dt * num("follow_per_s")))
	var close: bool = screen_x > puff.puff_x - puff.size.radius * num("reach_share")
	if close and absf(y - puff.swim.y) < puff.size.radius + num("reach_y"):
		if puff.mega.is_active():
			_beat(field, &"bonk")
		else:
			_hit(field)
		_leave()
		return
	if _t > num("give_up_s") or screen_x < num("lost_x"):
		_beat(field, &"escape")
		_leave()


func _leave() -> void:
	_state = State.LEAVING
	phase = Phase.DONE
