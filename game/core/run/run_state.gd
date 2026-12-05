class_name RunState
extends RefCounted
## One run's rules wired together (core/run/README.md, "One fixed step"): Puff, the generator, hazards, pickups,
## bubbles, score and stats. The run scene steps it with the two held thumbs and draws what it holds.

## Set on hazard_beaten events handed to the view when Puff beat it going fast (the "FAST!" pop).
const KEY_FAST := &"fast"

var model: PuffModel
var generator: Generator
var field: HazardField
var pickups: PickupField
var stream: BubbleStream
var score: Score
var stats: RunStats

var _events: Array[Dictionary] = []


func _init(tuning: TuningData, seed_value: int, warm_up_on: bool = true) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	model = PuffModel.new(tuning, warm_up_on)
	generator = Generator.new(tuning, rng)
	field = HazardField.new(tuning)
	pickups = PickupField.new(tuning, rng)
	stream = BubbleStream.new(tuning, rng)
	score = Score.new(tuning)
	stats = RunStats.new()


## One fixed step.
func step(swim: bool, puffing: bool, dt: float) -> void:
	if model.is_over:
		return
	stream.mark_step()
	model.floor_y = field.floor_at(model.distance + model.puff_x)
	model.step(swim, puffing, dt)
	for request: Dictionary in generator.advance(model, field):
		_spawn(request)
	if not model.is_over:
		field.step(dt, model)
		pickups.step(model, score, stats)
		stream.drop_passed(model.distance)
		stream.remove(model.gulp_bubbles(stream.positions, stream.radii, dt))
		for event: Dictionary in field.drain_events():
			_route(event)
		score.tick(model, dt)
		for _i: int in stream.take_finished_sets():
			score.full_set(model)
	stats.track(model, score)
	var happened: Array[Dictionary] = model.drain_events()
	stats.read_events(happened)
	_events.append_array(happened)


## Everything since the last call, Puff's events and the hazards' in step order, for the view's cues.
func drain_events() -> Array[Dictionary]:
	var out: Array[Dictionary] = _events.duplicate()
	_events.clear()
	return out


func is_over() -> bool:
	return model.is_over


func _spawn(request: Dictionary) -> void:
	if StringName(request[PickupField.KEY_KIND]) == BubbleStream.KIND:
		stream.add_set(request)
	else:
		pickups.spawn(request)


func _route(event: Dictionary) -> void:
	var name: StringName = event[Events.KEY_NAME]
	if name == Events.HAZARD_HIT:
		model.hit()
	elif name == Events.HAZARD_BEATEN:
		event[KEY_FAST] = score.is_fast(model)
		_beaten(event)
	if event.get("lose_linked", false):
		pickups.lose_linked(int(event[Hazard.KEY_LINK]))
	_events.append(event)


func _beaten(event: Dictionary) -> void:
	if event.has("points"):
		score.add(float(event["points"]))
	if event.has("award"):
		score.award(float(event["award"]), model)
	var counts: Dictionary = event.get("stats", {})
	model.mega.earn_stats(counts)
	for stat: String in counts:
		stats.add(StringName(stat), int(counts[stat]))
	if event.has("push_vy"):
		model.swim.vy = float(event["push_vy"])
