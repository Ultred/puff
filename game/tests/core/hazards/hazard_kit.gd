extends RefCounted
## Shared setup for the hazard and generator tests: real data, a seeded field, and a simple bot that holds a depth
## with one way of puffing. Hits are only recorded (PuffModel.hit is never called), so every encounter plays out.

enum Mode { SMALL, HOLD, RHYTHM }

const PuffKit := preload("res://tests/core/puff/puff_kit.gd")
const STEP: float = PuffKit.STEP
const RHYTHM_PUFF_S: float = 0.38
const RHYTHM_CYCLE_S: float = 0.71


static func tuning() -> TuningData:
	return PuffKit.tuning()


static func num(path: String) -> float:
	return PuffKit.num(path)


static func rng(seed_value: int = 1) -> RandomNumberGenerator:
	var out := RandomNumberGenerator.new()
	out.seed = seed_value
	return out


static func field() -> HazardField:
	return HazardField.new(tuning())


static func puff(at_y: float = 250.0) -> PuffModel:
	var out: PuffModel = PuffKit.model(false)
	out.swim.y = at_y
	return out


## A hazard `ahead` px in front of Puff's screen spot, as the generator would make it for pick `number`.
static func place(on: HazardField, kind: StringName, for_puff: PuffModel, ahead: float, args: Dictionary = {},
		number: int = 30) -> Hazard:
	var x: float = for_puff.distance + for_puff.puff_x + ahead
	var hazard: Hazard = HazardRegistry.make(tuning(), kind, x, number, args, on, rng(number))
	on.add(hazard)
	return hazard


## Puff of a fixed size that the step doesn't change (for answers that depend on an exact size).
static func set_size(for_puff: PuffModel, amount: float) -> void:
	for_puff.size.amount = amount
	for_puff.size.radius = for_puff.size.size_radius()


## Plays Puff for real: swims to hold `target_y` and puffs by `mode`. Returns every hazard event.
static func play(for_puff: PuffModel, on: HazardField, seconds: float, target_y: float, mode: Mode,
		until: Callable = Callable()) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for i: int in PuffKit.steps(seconds):
		var puffing: bool = mode == Mode.HOLD or (mode == Mode.RHYTHM and fmod(i * STEP, RHYTHM_CYCLE_S) < RHYTHM_PUFF_S)
		for_puff.floor_y = on.floor_at(for_puff.distance + for_puff.puff_x)
		for_puff.step(for_puff.swim.y > target_y, puffing, STEP)
		on.step(STEP, for_puff)
		events.append_array(on.drain_events())
		if until.is_valid() and until.call():
			break
	return events


## Moves Puff forward at a set speed without stepping it, so its size and depth stay exactly as set.
static func glide(for_puff: PuffModel, on: HazardField, seconds: float, speed: float,
		watch: Callable = Callable()) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for _i: int in PuffKit.steps(seconds):
		for_puff.speed = speed
		for_puff.distance += speed * STEP
		for_puff.time += STEP
		on.step(STEP, for_puff)
		events.append_array(on.drain_events())
		if watch.is_valid():
			watch.call()
	return events


static func count(events: Array[Dictionary], name: StringName, outcome: StringName = &"") -> int:
	var found: int = 0
	for event: Dictionary in events:
		if event[Events.KEY_NAME] == name and (outcome.is_empty() or event.get(Hazard.KEY_OUTCOME) == outcome):
			found += 1
	return found


static func hits(events: Array[Dictionary]) -> int:
	return count(events, Events.HAZARD_HIT)


## Seconds from a hazard's warning to the first step it could hit, while gliding at `speed`; -1 if it never could.
static func warning_lead(for_puff: PuffModel, on: HazardField, hazard: Hazard, seconds: float, speed: float) -> float:
	var seen: Dictionary = {"warned": -1.0, "armed": -1.0}
	var watch: Callable = func() -> void:
		if seen["warned"] < 0.0 and hazard.phase != Hazard.Phase.WAIT:
			seen["warned"] = for_puff.time
		if seen["armed"] < 0.0 and hazard.can_hit():
			seen["armed"] = for_puff.time
	glide(for_puff, on, seconds, speed, watch)
	if seen["armed"] < 0.0 or seen["warned"] < 0.0:
		return -1.0
	return seen["armed"] - seen["warned"]


## Fills the encounter cap with jellyfish `ahead` px in front of Puff, each its own pick, so all are warning at once.
static func crowd(on: HazardField, for_puff: PuffModel, ahead: float) -> void:
	for i: int in tuning().whole("generator.max_threats"):
		place(on, &"jelly", for_puff, ahead + i * 20.0, {"y": 120.0 + i * 60.0}, 100 + i)
