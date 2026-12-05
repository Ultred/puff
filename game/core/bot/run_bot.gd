class_name RunBot
extends RefCounted
## Plays a run for the simulator and tests: each fixed step it reads the run and sets the two thumbs, answering
## each hazard as RULES.md says, late by a reaction time and now and then a fumble (data/bot.json), so it isn't perfect.

## The thumbs for this step: hand them to RunState.step.
var swim: bool = false
var puff: bool = false

var _tuning: TuningData
var _rng: RandomNumberGenerator
var _answers: Dictionary[StringName, BotAnswer]
## Each hazard it is dealing with: x = the run time it starts acting on it, y = its aiming error.
var _seen: Dictionary[Hazard, Vector2] = {}
var _want: BotIntent.Want = BotIntent.Want.NONE
var _rhythm_t: float = 0.0


## `rng` is the bot's own: sharing the run's would change the run it plays.
func _init(tuning: TuningData, rng: RandomNumberGenerator) -> void:
	_tuning = tuning
	_rng = rng
	_answers = BotAnswers.by_kind(tuning)


## Reads the run after its last step and sets `swim` and `puff` for the next one.
func decide(run: RunState, dt: float) -> void:
	var model: PuffModel = run.model
	var want: BotIntent.Want = BotIntent.Want.NONE
	var y: float = NAN
	var first_eta: float = INF
	# Mega smashes whatever it reaches before it runs out, so only what comes after matters.
	var mega_s: float = model.mega.meter / _tuning.num("puff.mega.drain_boosting_per_s") if model.mega.is_active() else 0.0
	for intent: BotIntent in _read_hazards(run.field, model):
		if intent.eta < mega_s:
			continue
		# Puff comes out of a Mega fully puffed: hold to save it when something lands just after it would end.
		if mega_s > 0.0 and intent.eta < mega_s + _num("steer.mega_save_s"):
			want = BotIntent.Want.BIG
		if want == BotIntent.Want.NONE:
			want = intent.want
			first_eta = intent.eta
		# Something that must be met small (a jellyfish, a clam) right behind a puff-up answer wins: big there is a hit.
		elif want == BotIntent.Want.BIG and intent.want == BotIntent.Want.SMALL:
			if first_eta < INF and intent.eta - first_eta < _num("steer.small_wins_s"):
				want = BotIntent.Want.SMALL
		if is_nan(y):
			y = intent.y
	if is_nan(y):
		y = _seek_y(run, model)
	if want == BotIntent.Want.NONE and not model.mega.is_active():
		want = _free_want(run, model)
	puff = _thumb(want, dt)
	swim = _stop_y(model) > y


## What the hazards it has noticed ask, soonest first.
func _read_hazards(field: HazardField, model: PuffModel) -> Array[BotIntent]:
	var kept: Dictionary[Hazard, Vector2] = {}
	var out: Array[BotIntent] = []
	for hazard: Hazard in field.hazards:
		var answer: BotAnswer = _answers.get(hazard.kind)
		if answer == null or not answer.relevant(hazard, model, field):
			continue
		var seen: Vector2 = _seen[hazard] if _seen.has(hazard) else _notice(model)
		kept[hazard] = seen
		if model.time >= seen.x:
			out.append(answer.read(hazard, model, field, seen.y))
	_seen = kept
	out.sort_custom(func(a: BotIntent, b: BotIntent) -> bool: return a.eta < b.eta)
	return out


## A newly seen hazard: when the bot starts acting on it (reaction, sometimes a fumble) and how far off it aims.
func _notice(model: PuffModel) -> Vector2:
	var reaction: Array = _tuning.list("bot.skill.reaction_s")
	var delay: float = Rng.between(_rng, float(reaction[0]), float(reaction[1]))
	if _rng.randf() < _num("skill.fumble_chance"):
		delay += _num("skill.fumble_s")
	var jitter: float = _num("skill.aim_jitter_px")
	return Vector2(model.time + delay, Rng.between(_rng, -jitter, jitter))


## The height of the nearest bubble ahead (or pickup, when O2 allows), else the cruising depth.
func _seek_y(run: RunState, model: PuffModel) -> float:
	var mouth: float = model.centre().x
	var reach: float = _num("steer.seek_px")
	var best_x: float = INF
	var best_y: float = _num("steer.cruise_y")
	for at: Vector2 in run.stream.positions:
		if at.x > mouth and at.x - mouth < reach and at.x < best_x:
			best_x = at.x
			best_y = at.y
	if model.oxygen.level < _num("steer.pearls_above_o2"):
		return best_y
	for pickup: Pickup in run.pickups.pickups:
		var at: Vector2 = pickup.position
		if pickup.taken or pickup.lost or at.x <= mouth or at.x - mouth >= reach or at.x >= best_x:
			continue
		best_x = at.x
		best_y = at.y - _seek_num(pickup.kind, "rise_px")
	return best_y


## With no hazard to answer: puff to gulp bubbles in reach, boost over a buried pearl or when O2 is high.
func _free_want(run: RunState, model: PuffModel) -> BotIntent.Want:
	var mouth: Vector2 = model.centre()
	var reach: float = model.gulp.reach(model.size.amount, true, false)
	for at: Vector2 in run.stream.positions:
		if at.distance_to(mouth) < reach and model.oxygen.level > 0.0:
			return BotIntent.Want.BIG
	for pickup: Pickup in run.pickups.pickups:
		var ahead: float = pickup.position.x - mouth.x
		if not (pickup.taken or pickup.lost) and ahead > 0.0 and ahead < _seek_num(pickup.kind, "boost_px"):
			return BotIntent.Want.BOOST
	if model.oxygen.level > _num("steer.boost_above_o2"):
		return BotIntent.Want.BOOST
	return BotIntent.Want.NONE


# Where Puff would come to rest if it started braking now (letting go while rising, swimming while sinking), a
# look-ahead later: steering on this stops it at the target instead of gliding past it.
func _stop_y(model: PuffModel) -> float:
	var vy: float = model.swim.vy
	var a: float = model.size.amount
	var brake: float
	if vy < 0.0:
		brake = _tuning.num("puff.swim.sink") + _tuning.num("puff.swim.sink_added_when_big") * a
	elif model.mega.is_active():
		brake = _tuning.num("puff.swim.mega_lift")
	else:
		brake = _tuning.num("puff.swim.lift") - _tuning.num("puff.swim.lift_lost_when_big") * a
	return model.swim.y + vy * _num("steer.look_ahead_s") + vy * absf(vy) / (2.0 * brake)


func _thumb(want: BotIntent.Want, dt: float) -> bool:
	if want != _want:
		_want = want
		_rhythm_t = 0.0
	if want == BotIntent.Want.BOOST:
		var cycle: float = _num("rhythm.puff_s") + _num("rhythm.release_s")
		var held: bool = fmod(_rhythm_t, cycle) < _num("rhythm.puff_s")
		_rhythm_t += dt
		return held
	return want == BotIntent.Want.BIG


func _num(path: String) -> float:
	return _tuning.num("bot." + path)


## A per-kind seek number from data/bot.json "seek" (a buried pearl's rise and boost window), 0 when unset.
func _seek_num(kind: StringName, key: String) -> float:
	var path: String = "bot.seek.%s.%s" % [kind, key]
	return _tuning.num(path) if _tuning.has(path) else 0.0
