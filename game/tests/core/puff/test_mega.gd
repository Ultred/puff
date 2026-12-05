extends GutTest
## Mega Puff: a full Mega meter overfills Puff; let go and it blasts forward past the normal cap, then hands over.

const Kit := preload("res://tests/core/puff/puff_kit.gd")


func test_a_full_meter_starts_mega() -> void:
	var puff: PuffModel = Kit.model()
	puff.mega.charge.fill(puff.mega.charge.cost())
	Kit.run(puff, false, false, Kit.STEP)
	assert_eq(Kit.count(puff, Events.MEGA_START), 1)
	assert_true(puff.mega.is_active())
	assert_eq(puff.mega.charge.points, 0.0)
	assert_almost_eq(puff.size.amount, 1.0, 0.01, "fully puffed as it starts")
	assert_true(puff.is_big())


func test_released_mega_beats_the_normal_cap() -> void:
	var puff: PuffModel = Kit.model()
	puff.start_mega()
	Kit.run(puff, false, false, 0.5)
	assert_gt(puff.boost.multiplier, Kit.num("puff.jet.speed_cap"))
	assert_lte(puff.boost.multiplier, Kit.num("puff.mega.speed_min") + Kit.num("puff.mega.speed_gain"))
	assert_eq(Kit.count(puff, Events.MEGA_BOOST), 1)


func test_holding_mega_saves_it() -> void:
	var held: PuffModel = Kit.model()
	var let_go: PuffModel = Kit.model()
	held.start_mega()
	let_go.start_mega()
	Kit.run(held, false, true, 1.0)
	Kit.run(let_go, false, false, 1.0)
	var full: float = Kit.num("puff.mega.full")
	assert_almost_eq(full - held.mega.meter, Kit.num("puff.mega.drain_holding_per_s"), 0.01)
	assert_almost_eq(full - let_go.mega.meter, Kit.num("puff.mega.drain_boosting_per_s"), 0.01)
	assert_almost_eq(held.boost.multiplier, Kit.num("puff.mega.speed_holding"), 0.05)


func test_mega_runs_out_and_hands_over_to_a_boost() -> void:
	var puff: PuffModel = Kit.model()
	puff.start_mega()
	var ended: bool = Kit.run_until(puff, false, false, 10.0, func() -> bool: return not puff.mega.is_active())
	assert_true(ended)
	var lasts: float = Kit.num("puff.mega.full") / Kit.num("puff.mega.drain_boosting_per_s")
	assert_almost_eq(puff.time, lasts, Kit.STEP * 1.5)
	assert_eq(Kit.count(puff, Events.MEGA_END), 1)
	assert_gt(puff.boost.jet, Kit.num("puff.mega.end_jet") - 0.1, "keeps boosting")
	assert_gte(puff.boost.multiplier, Kit.num("puff.mega.end_mul"))


func test_puff_shrinks_with_the_meter_and_comes_out_small() -> void:
	var puff: PuffModel = Kit.model()
	puff.start_mega()
	Kit.run(puff, false, false, 2.0)
	assert_almost_eq(puff.size.amount, puff.mega.share(), 0.0001, "the size follows the meter")
	assert_lt(puff.size.amount, 0.6)
	Kit.run_until(puff, false, false, 10.0, func() -> bool: return not puff.mega.is_active())
	assert_true(puff.size.amount < 0.05, "he is small as Mega ends")
	Kit.run(puff, false, false, 0.4)
	assert_true(puff.is_small(), "and deflates normally after it")


func test_mega_shrugs_off_hits() -> void:
	var puff: PuffModel = Kit.model()
	puff.start_mega()
	assert_false(puff.hit())
	assert_false(puff.is_over)


func test_starting_mega_clears_the_jet_and_refills_o2() -> void:
	var puff: PuffModel = Kit.model()
	puff.boost.jet = 1.0
	puff.oxygen.level = 20.0
	puff.start_mega()
	assert_eq(puff.boost.jet, 0.0)
	assert_eq(puff.oxygen.level, puff.oxygen.capacity)


func test_a_full_meter_waits_through_a_running_mega() -> void:
	var puff: PuffModel = Kit.model()
	puff.start_mega()
	puff.mega.charge.points = puff.mega.charge.cost()
	Kit.run(puff, false, false, 1.0)
	assert_eq(Kit.count(puff, Events.MEGA_START), 1, "no second Mega while one runs")
	Kit.run_until(puff, false, false, 10.0, func() -> bool: return Kit.count(puff, Events.MEGA_START) == 2)
	assert_eq(Kit.count(puff, Events.MEGA_START), 2, "the waiting meter starts the next one when Mega ends")
