extends RefCounted
## Shared setup for the Puff model tests: the real data/*.json numbers and a fixed 60 Hz stepper.

const STEP: float = 1.0 / 60.0
const TuningScript := preload("res://autoload/tuning.gd")

static var _tuning: TuningData


static func tuning() -> TuningData:
	if _tuning == null:
		_tuning = TuningScript.load_all()
	return _tuning


static func num(path: String) -> float:
	return tuning().num(path)


static func model(warm_up_on: bool = false) -> PuffModel:
	return PuffModel.new(tuning(), warm_up_on)


static func steps(seconds: float) -> int:
	return roundi(seconds / STEP)


static func run(puff: PuffModel, swim: bool, puffing: bool, seconds: float) -> void:
	for _i: int in steps(seconds):
		puff.step(swim, puffing, STEP)


## Steps until `done` returns true; returns false if it never did within the time.
static func run_until(puff: PuffModel, swim: bool, puffing: bool, seconds: float, done: Callable) -> bool:
	for _i: int in steps(seconds):
		puff.step(swim, puffing, STEP)
		if done.call():
			return true
	return false


## Steps and returns the highest value `read` gave along the way.
static func run_max(puff: PuffModel, swim: bool, puffing: bool, seconds: float, read: Callable) -> float:
	var top: float = -INF
	for _i: int in steps(seconds):
		puff.step(swim, puffing, STEP)
		top = maxf(top, read.call())
	return top


## The prototype's good rhythm: short puffs let go quickly, `times` over.
static func rhythm(puff: PuffModel, times: int, hold_s: float = 0.38, let_go_s: float = 0.33) -> void:
	for _i: int in times:
		run(puff, false, true, hold_s)
		run(puff, false, false, let_go_s)


static func count(puff: PuffModel, event: StringName) -> int:
	return Events.count(puff.events, event)
