class_name Seabird
extends Hazard
## Watches the surface: hang near the top too long and a shadow warns, then a bird dives in.
## A big Puff is too spiky (it drops him); anything smaller is snatched. Staying deep never calls it.

enum State { IDLE, SHADOW, DIVE, UP }

## The beak's depth, for the view; x is where it dives (world).
var beak_y: float = 0.0

var _state: State = State.IDLE
var _t: float = 0.0
var _cooldown: float
var _near_top: float = 0.0
var _struck_puff: bool = false


func _configure(_args: Dictionary, _field: HazardField, _rng: RandomNumberGenerator) -> void:
	_cooldown = num("first_cooldown_s")


func step(dt: float, puff: PuffModel, field: HazardField) -> void:
	_watch(dt, puff, field)
	if _state == State.IDLE:
		return
	_t += dt
	if _state == State.SHADOW and _t > _warn_s(field):
		_state = State.DIVE
		_t = 0.0
		phase = Phase.ACTIVE
		_strike(field)
	if _state == State.DIVE:
		_dive(puff, field)
	if _state == State.UP:
		beak_y -= num("rise_speed") * dt
		if beak_y < field.surface_y - num("gone_above"):
			_rest(num("cooldown_s"))
	if _state == State.SHADOW and _screen_x(puff) < -num("missed_px"):
		_rest(num("missed_cooldown_s"))


## Counts time spent near the surface and sends a bird once it's been too long.
func _watch(dt: float, puff: PuffModel, field: HazardField) -> void:
	_cooldown -= dt
	if puff.swim.y < field.surface_y + num("watch_depth"):
		_near_top += dt
	else:
		_near_top = maxf(0.0, _near_top - dt * num("watch_decay"))
	if _state != State.IDLE or _cooldown > 0.0 or _near_top <= num("watch_s"):
		return
	var life_s: float = num("first_warn_s") + num("dive_max_s")
	if not field.has_room(puff, puff.speed * life_s, self):
		return
	# It aims where Puff will be when the warning ends, a little further for a deeper Puff.
	var depth: float = clampf((puff.swim.y - field.surface_y + num("depth_offset")) / num("depth_span"), 0.0, 1.0)
	x = puff.distance + puff.puff_x + puff.speed * (_warn_s(field) + num("lead_per_depth") * depth)
	y = field.surface_y
	beak_y = field.surface_y - num("start_above")
	_near_top = 0.0
	_struck_puff = false
	_state = State.SHADOW
	_t = 0.0
	_warn(field)


func _dive(puff: PuffModel, field: HazardField) -> void:
	var top: float = field.surface_y - num("start_above")
	var dive_s: float = num("dive_s") * (1.0 - num("heat_dive_share") * heat(puff))
	beak_y = lerpf(top, field.surface_y + num("dive_depth"), minf(1.0, _t / dive_s))
	var beak: Vector2 = Vector2(x, beak_y)
	var reach: float = _gap_to(puff.centre(), beak - Vector2(0.0, num("beak_up")), beak + Vector2(0.0, num("beak_down")))
	if not _struck_puff and reach < puff.size.radius + num("reach"):
		_struck_puff = true
		if puff.is_big():
			_beat(field, &"dropped")
		else:
			_hit(field)
		_fly_up()
	if _t > num("dive_max_s"):
		_fly_up()


func _fly_up() -> void:
	_state = State.UP
	_t = 0.0
	phase = Phase.DONE


func _rest(cooldown: float) -> void:
	_state = State.IDLE
	_cooldown = cooldown
	phase = Phase.WAIT
