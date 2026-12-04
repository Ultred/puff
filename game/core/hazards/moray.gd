class_name Moray
extends Hazard
## Hides in the sand; a red reach zone warns, then it lunges up.
## Half a puff bonks it; boosting past or swimming above beats it.

enum State { HIDE, WARN, LUNGE, BACK, DONE }

## 0 hidden .. 1 fully out, for the view and the bite.
var extension: float = 0.0
## The head in world space, for the view.
var head: Vector2 = Vector2.ZERO

var _state: State = State.HIDE
var _t: float = 0.0
var _bit: bool = false
var _passed: bool = false


func _configure(_args: Dictionary, field: HazardField, _rng: RandomNumberGenerator) -> void:
	y = field.floor_at(x)


func step(dt: float, puff: PuffModel, field: HazardField) -> void:
	var sx: float = _screen_x(puff)
	var warn_s: float = _warn_s(field)
	var reach_ahead: float = puff.ramp.at(puff.distance) * num("trigger_mul") * warn_s + num("trigger_px")
	if _state == State.HIDE and sx - puff.puff_x < reach_ahead and sx > puff.puff_x - num("behind_px"):
		_state = State.WARN
		_t = 0.0
		_warn(field)
	_t += dt
	if _state == State.WARN and _t > warn_s:
		_state = State.LUNGE
		_t = 0.0
		field.mark_seen(kind)
		_strike(field)
	_extend(dt)
	head = Vector2(x - num("head_dx") * extension, y - num("length") * extension)
	var live: bool = (_state == State.LUNGE or _state == State.BACK) and not _bit and extension > num("min_extension")
	if live and _gap_to(puff.centre(), Vector2(x, y), head) < puff.size.radius + num("reach"):
		_bite(puff, field)
	if not _passed and sx < puff.puff_x - num("pass_px"):
		_passed = true
		if not _bit and _state != State.HIDE:
			_beat(field, &"outran" if _state == State.WARN else &"dodged")
	_set_phase()
	_drop_when_behind(puff, field)


func _extend(dt: float) -> void:
	if _state == State.LUNGE:
		extension = minf(1.0, extension + dt / num("lunge_s"))
		if _t > num("lunge_hold_s"):
			_state = State.BACK
			_t = 0.0
	if _state == State.BACK:
		extension = maxf(0.0, extension - dt / num("back_s"))
		if extension <= 0.0:
			_state = State.DONE


func _bite(puff: PuffModel, field: HazardField) -> void:
	_bit = true
	_state = State.BACK
	if puff.is_big() or puff.size.size_radius() >= num("bonk_radius"):
		_beat(field, &"bonk")
	else:
		_hit(field)


func _set_phase() -> void:
	match _state:
		State.HIDE:
			phase = Phase.WAIT
		State.WARN:
			phase = Phase.WARN
		_:
			var biting: bool = (_state == State.LUNGE or _state == State.BACK) and not _bit and not _passed
			phase = Phase.ACTIVE if biting else Phase.DONE
