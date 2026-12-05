class_name PuffModel
extends RefCounted
## Puff in one run: step it at a fixed rate with the two held thumbs; it moves, breathes, boosts and logs events.

## What happened since the last drain_events() (see Events); the parts share this list, so it is read-only.
var events: Array[Dictionary]:
	get:
		return _events
	set(_value):
		assert(false, "events is shared with the puff parts; use drain_events()")
## Run seconds since the start.
var time: float = 0.0
## Pixels travelled; the world scrolls by it.
var distance: float = 0.0
## Pixels per second this step.
var speed: float = 0.0
## The sea floor under Puff; the run sets it from its terrain before each step.
var floor_y: float
var puff_x: float
var has_shield: bool = false
var is_over: bool = false
var puffing: bool = false

var size: PuffSize
var oxygen: Oxygen
var boost: Boost
var mega: Mega
var flow: Flow
var swim: Swim
var gulp: Gulp
var warm_up: WarmUp
var ramp: SpeedRamp

var _events: Array[Dictionary] = []
var _flow_ups_seen: int = 0


func _init(tuning: TuningData, warm_up_on: bool = true) -> void:
	floor_y = tuning.num("field.height")
	puff_x = tuning.num("field.puff_x")
	size = PuffSize.new(tuning)
	oxygen = Oxygen.new(tuning)
	boost = Boost.new(tuning, _events)
	mega = Mega.new(tuning, _events)
	flow = Flow.new(tuning, _events)
	swim = Swim.new(tuning, _events)
	gulp = Gulp.new(tuning)
	warm_up = WarmUp.new(tuning, warm_up_on)
	ramp = SpeedRamp.new(tuning)


## Hands over what happened since the last call and empties the shared list in place.
func drain_events() -> Array[Dictionary]:
	var out: Array[Dictionary] = _events.duplicate()
	_events.clear()
	return out


## One fixed step. The order matches the prototype's update, so its feel carries over.
func step(input_swim: bool, input_puff: bool, dt: float) -> void:
	if is_over:
		return
	puffing = input_puff
	time += dt
	gulp.tick(dt)
	warm_up.tick(dt)
	_feed_mega(dt)
	_breathe(dt)
	if is_over:
		return
	size.ease_radius(mega.share(), dt)
	swim.step(input_swim, size.amount, mega.is_active(), size.radius, floor_y, dt)
	_move(dt)


## Bubbles near Puff, in world positions (x includes distance): pulls them in place, returns the swallowed indices.
func gulp_bubbles(positions: Array[Vector2], radii: PackedFloat32Array, dt: float) -> PackedInt32Array:
	var reach: float = gulp.reach(size.amount, puffing, mega.is_active())
	var swallowed: PackedInt32Array = gulp.pull(positions, radii, centre(), size.radius, reach, dt)
	for _i: int in swallowed:
		_swallow()
	return swallowed


## Something hit Puff. Returns true when it ended the run.
func hit() -> bool:
	if is_over:
		return true
	if mega.is_active() or warm_up.is_invulnerable():
		return false
	flow.lose()
	if warm_up.is_on(time):
		mega.charge.lose_hit()
		oxygen.level = maxf(warm_up.hit_o2_min, oxygen.level - warm_up.hit_cost)
		warm_up.start_safety()
		Events.add(events, Events.HURT, {&"o2": oxygen.level})
		return false
	if has_shield:
		has_shield = false
		Events.add(events, Events.SHIELD_SAVED)
		return false
	mega.charge.lose_hit()
	_end(Events.CAUGHT)
	return true


## A Bubble Shield: one saves one hit; a second taken while one is on doesn't stack, it refreshes (a bonus).
func take_shield() -> void:
	if has_shield:
		Events.add(_events, Events.SHIELD_BONUS)
	has_shield = true
	Events.add(_events, Events.SHIELD_UP)


## Mega from a power-up or the opening script, as well as from a full Mega meter.
func start_mega() -> void:
	mega.start()
	size.fill()
	oxygen.refill()
	boost.clear_jet()


func centre() -> Vector2:
	return Vector2(distance + puff_x, swim.y)


func is_big() -> bool:
	return mega.is_active() or size.is_big()


func is_small() -> bool:
	return not mega.is_active() and size.is_small()


func _breathe(dt: float) -> void:
	if mega.is_active():
		if mega.drain(puffing, dt):
			boost.hand_over(mega.end_jet, mega.end_multiplier)
		size.follow_mega(mega.share())
	elif puffing and oxygen.level > 0.0 and not size.is_full():
		size.inflate(dt)
		oxygen.spend_inflating(dt)
	elif not puffing:
		size.deflate(dt)
	if not mega.is_active():
		oxygen.drain(puffing and size.is_full(), dt)
	if warm_up.is_on(time):
		oxygen.keep_at_least(warm_up.o2_floor)
	if oxygen.step_gasp(dt):
		_end(Events.FAINT)


func _move(dt: float) -> void:
	var released: float = size.take_released()
	if flow.track_release(puffing, size.amount, mega.is_active(), time, dt):
		boost.add_chain_kick(flow.level)
		if flow.chain_perfect:
			mega.earn(&"perfect_release")
	flow.tick(dt)
	if released > 0.0 and not mega.is_active():
		boost.add_release(released, flow.level)
	boost.decay(puffing, dt)
	var wanted: float
	if mega.is_active():
		wanted = mega.speed_multiplier(puffing)
	else:
		wanted = boost.target(size.speed_multiplier(), flow.level)
	mega.note_boosting(puffing)
	boost.ease_toward(wanted, dt)
	speed = ramp.at(distance) * boost.multiplier * flow.speed_factor()
	distance += speed * dt


func _swallow() -> void:
	var overflow: bool = oxygen.gulp()
	Events.add(events, Events.GULP, {&"note": gulp.next_note(), &"overflow": overflow})
	if overflow:
		mega.earn(&"overflow", false)


# FLOW level-ups since the last step fill the meter (some come from the run's awards and full sets between steps).
func _feed_mega(dt: float) -> void:
	for _i: int in flow.level_ups - _flow_ups_seen:
		mega.earn(&"flow_up")
	_flow_ups_seen = flow.level_ups
	if mega.tick_charge(dt):
		start_mega()


func _end(cause: StringName) -> void:
	is_over = true
	Events.add(events, cause)
