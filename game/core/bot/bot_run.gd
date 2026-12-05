class_name BotRun
extends RefCounted
## One seeded run played by the RunBot at the fixed step, for the simulator and the tests.

## `end` when the run reached the time cap still alive.
const END_CAP := "cap"
## `end` when Puff fainted at 0 O2.
const END_O2 := "o2"
# The bot's RNG is seeded apart from the run's so its choices never shift the run's layout.
const BOT_SEED_SALT := 7919

var run: RunState
var bot: RunBot
## What ended the run: the hazard id that caught Puff, END_O2, or END_CAP while it is still going.
var end: String = END_CAP

var _dt: float


func _init(tuning: TuningData, seed_value: int, warm_up_on: bool = true) -> void:
	run = RunState.new(tuning, seed_value, warm_up_on)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * BOT_SEED_SALT + 1
	bot = RunBot.new(tuning, rng)
	_dt = 1.0 / tuning.num("run.step_hz")


## One fixed step: the bot reads the run, then the run steps. Returns the step's events.
func step() -> Array[Dictionary]:
	bot.decide(run, _dt)
	run.step(bot.swim, bot.puff, _dt)
	var events: Array[Dictionary] = run.drain_events()
	if run.is_over():
		end = cause(events)
	return events


## Plays to the end or `cap_s`; returns {metres, seconds, pearls, score, megas, earned_megas, first_earned_s, end};
## first_earned_s is when the Mega meter first started a Mega (-1 if it never did).
static func play(tuning: TuningData, seed_value: int, cap_s: float, warm_up_on: bool = true) -> Dictionary:
	var played := BotRun.new(tuning, seed_value, warm_up_on)
	var first_earned: float = -1.0
	while not played.run.is_over() and played.run.model.time < cap_s:
		played.step()
		if first_earned < 0.0 and played.run.model.mega.charge.earned > 0:
			first_earned = played.run.model.time
	var state: RunState = played.run
	return {
		"metres": float(state.stats.distance_m),
		"seconds": state.model.time,
		"pearls": float(state.stats.count(RunStats.PEARLS)),
		"score": float(state.score.value(state.model.distance)),
		"megas": float(state.stats.count(RunStats.MEGAS)),
		"earned_megas": float(state.model.mega.charge.earned),
		"first_earned_s": first_earned,
		"end": played.end,
	}


## What ended the run, from the events of its last step: the hazard that caught Puff, or END_O2 for a faint.
static func cause(events: Array[Dictionary]) -> String:
	var hazard: String = END_O2
	for event: Dictionary in events:
		if event[Events.KEY_NAME] == Events.HAZARD_HIT:
			hazard = String(event[Hazard.KEY_HAZARD])
		elif event[Events.KEY_NAME] == Events.CAUGHT:
			return hazard
	return END_O2
