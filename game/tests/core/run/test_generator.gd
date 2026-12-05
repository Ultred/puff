extends GutTest
## The random run: the same seed makes the same run, never more than 3 encounters warn or threaten at once,
## every pattern and combo it can place has an answer, and clams leave a wider gap early on.

const Kit := preload("res://tests/core/hazards/hazard_kit.gd")
const DEPTHS: Array[float] = [280.0, 220.0, 340.0, 160.0, 400.0, 110.0, 455.0]
const MODES: Array[Kit.Mode] = [Kit.Mode.SMALL, Kit.Mode.RHYTHM, Kit.Mode.HOLD]
const SPEEDS: Array[float] = [345.0, 600.0, 1000.0, 1500.0]


## Glides a run through the generator with changing speed and depth; `check` sees the field every step.
func _run(seed_value: int, seconds: float, check: Callable = Callable()) -> Array:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff()
	var generator := Generator.new(Kit.tuning(), Kit.rng(seed_value))
	var pace: RandomNumberGenerator = Kit.rng(seed_value + 1000)
	var requests: Array[Dictionary] = []
	var elapsed: float = 0.0
	while elapsed < seconds:
		puff.swim.y = 90.0 if pace.randf() < 0.3 else Rng.between(pace, 150.0, 440.0)
		var watch: Callable = func() -> void:
			requests.append_array(generator.advance(puff, field))
			if check.is_valid():
				check.call(field)
		Kit.glide(puff, field, 1.0, SPEEDS[pace.randi_range(0, SPEEDS.size() - 1)], watch)
		elapsed += 1.0
	return [generator, field, requests]


func _layout(made: Array) -> Array:
	var out: Array = [made[0].history, made[2]]
	for hazard: Hazard in made[1].hazards:
		out.append([hazard.kind, hazard.x, hazard.y])
	return out


func test_the_same_seed_makes_the_same_run() -> void:
	assert_eq(_layout(_run(5, 60.0)), _layout(_run(5, 60.0)))
	assert_ne(_run(5, 60.0)[0].history, _run(6, 60.0)[0].history)


func test_never_more_than_three_encounters_at_once() -> void:
	var cap: int = Kit.tuning().whole("generator.max_threats")
	var worst: Array[int] = [0]
	var check: Callable = func(field: HazardField) -> void:
		worst[0] = maxi(worst[0], field.threats())
	for seed_value: int in [1, 2, 3, 4, 5, 6]:
		_run(seed_value, 150.0, check)
	assert_lte(worst[0], cap)
	assert_gte(worst[0], 2, "encounters do overlap, so the cap is what holds them")


func test_every_pattern_and_combo_has_an_answer() -> void:
	var patterns: Dictionary = Kit.tuning().table("generator.patterns")
	for pattern: String in patterns:
		if patterns[pattern].has("one_of"):
			continue
		for number: int in [10, 30]:
			for seed_value: int in [1, 2, 3]:
				assert_true(_answer_exists(StringName(pattern), number, seed_value),
					"%s (pick %d, seed %d) has an answer" % [pattern, number, seed_value])


func test_clams_leave_a_wider_gap_in_the_first_picks() -> void:
	var gaps: Dictionary = Kit.tuning().table("generator.patterns")["clam"]["place"][0]["args"]["min_gap"]
	var clams: Dictionary = {}
	var check: Callable = func(field: HazardField) -> void:
		for hazard: Hazard in field.hazards:
			if hazard is GiantClam:
				clams[hazard.group] = (hazard as GiantClam).min_gap
	var generator: Generator = _run(2, 240.0, check)[0]
	var seen: Dictionary = {true: 0, false: 0}
	for group: int in clams:
		if generator.history[group - 1] != &"clam":
			continue
		var early: bool = group < int(gaps["early_until"])
		seen[early] += 1
		if early:
			assert_eq(clams[group], float(gaps["early"]), "clam from pick %d" % group)
		else:
			# Later in a hot run the gap closes a little tighter, never below what a small Puff fits through.
			assert_lte(clams[group], float(gaps["then"]), "clam from pick %d" % group)
			assert_gte(clams[group], Kit.num("hazards.kinds.clam.heat_min_gap_floor"), "clam from pick %d" % group)
	assert_gt(seen[true], 0, "the opening's clam")
	assert_gt(seen[false], 0, "a later clam")


## Some depth (a fixed one, or lined up with one of the pattern's hazards, like aiming for a clam's pearl)
## and way of puffing gets Puff past the whole pattern without a hit.
func _answer_exists(pattern: StringName, number: int, seed_value: int) -> bool:
	var depths: Array[float] = DEPTHS.duplicate()
	for hazard: Hazard in _place(pattern, number, seed_value, Kit.field(), Kit.puff())[0]:
		depths.append(hazard.y)
	for mode: Kit.Mode in MODES:
		for depth: float in depths:
			if _survives(pattern, number, seed_value, depth, mode):
				return true
	return false


func _survives(pattern: StringName, number: int, seed_value: int, depth: float, mode: Kit.Mode) -> bool:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff(depth)
	var hazards: Array[Hazard] = _place(pattern, number, seed_value, field, puff)[0]
	for hazard: Hazard in hazards:
		field.add(hazard)
	var finished: Callable = func() -> bool:
		for hazard: Hazard in hazards:
			if hazard.phase != Hazard.Phase.DONE and hazard.phase != Hazard.Phase.GONE:
				return false
		return true
	return Kit.hits(Kit.play(puff, field, 16.0, depth, mode, finished)) == 0


## The pattern as the generator places it for pick `number`, one screen ahead; late picks meet it further into the run.
func _place(pattern: StringName, number: int, seed_value: int, field: HazardField, puff: PuffModel) -> Array:
	puff.distance = 0.0 if number < Kit.tuning().whole("generator.late_after") else 20000.0
	var placer := GeneratorPlacer.new(Kit.tuning(), Kit.rng(seed_value))
	var hazards: Array[Hazard] = []
	var requests: Array[Dictionary] = []
	placer.place(pattern, puff.distance + Kit.num("generator.ahead_px"), number, "", field, hazards, requests)
	return [hazards, requests]
