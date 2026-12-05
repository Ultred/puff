extends GutTest
## The Mega meter is earned with skill: FLOW, perfect releases and beaten hazards fill it, overflow only trickles,
## each earned Mega costs more, a landed hit and idling drain it.

const Kit := preload("res://tests/core/puff/puff_kit.gd")


func _fill(source: String) -> float:
	return Kit.num("puff.mega.meter.fill." + source)


func _per_stat(stat: String) -> float:
	return Kit.num("puff.mega.meter.fill_per_stat." + stat)


func test_a_flow_level_up_fills_the_meter() -> void:
	var puff: PuffModel = Kit.model()
	puff.flow.add()
	puff.step(false, false, Kit.STEP)
	assert_eq(puff.mega.charge.points, _fill("flow_up"))


func test_a_release_in_the_good_rhythm_fills_more_than_a_slow_chain() -> void:
	var perfect: PuffModel = Kit.model()
	var slow: PuffModel = Kit.model()
	Kit.rhythm(perfect, 3)
	Kit.rhythm(slow, 3, 0.9, 0.33)
	assert_eq(Kit.count(perfect, Events.CHAIN), 2)
	assert_eq(Kit.count(slow, Events.CHAIN), 2, "a slow puff still chains")
	assert_almost_eq(perfect.mega.charge.points - slow.mega.charge.points, 2.0 * _fill("perfect_release"), 0.001)


func test_getting_past_or_bonking_a_hazard_fills_by_its_stats() -> void:
	var puff: PuffModel = Kit.model()
	puff.mega.earn_stats({"dodges": 1})
	assert_eq(puff.mega.charge.points, _per_stat("dodges"))
	puff.mega.earn_stats({"bonks": 1, "pearls": 1})
	assert_eq(puff.mega.charge.points, _per_stat("dodges") + _per_stat("bonks"), "a pearl alone earns nothing")


func test_the_clam_pearl_counts_as_an_escape() -> void:
	var puff: PuffModel = Kit.model()
	var pearl: Pickup = PickupRegistry.make(Kit.tuning(), &"clam_pearl", puff.centre() - Vector2(400.0, 0.0))
	assert_true(pearl.try_take(puff, Score.new(Kit.tuning()), RunStats.new()))
	assert_eq(puff.mega.charge.points, _per_stat("escapes"))


func test_nothing_fills_the_meter_during_mega() -> void:
	var puff: PuffModel = Kit.model()
	puff.start_mega()
	puff.mega.earn_stats({"escapes": 1})
	puff.mega.earn(&"flow_up")
	assert_eq(puff.mega.charge.points, 0.0)


func test_each_earned_mega_costs_more_and_the_last_cost_repeats() -> void:
	var costs: Array = Kit.tuning().list("puff.mega.meter.costs")
	var puff: PuffModel = Kit.model()
	for i: int in costs.size() + 1:
		assert_eq(puff.mega.charge.cost(), float(costs[mini(i, costs.size() - 1)]))
		puff.mega.charge.fill(puff.mega.charge.cost())
		Kit.run_until(puff, false, false, 1.0, func() -> bool: return puff.mega.is_active())
		assert_eq(puff.mega.charge.earned, i + 1)
		Kit.run_until(puff, false, false, 10.0, func() -> bool: return not puff.mega.is_active())


func test_a_power_up_mega_keeps_the_meter_and_its_cost() -> void:
	var puff: PuffModel = Kit.model()
	puff.mega.charge.fill(30.0)
	puff.start_mega()
	assert_eq(puff.mega.charge.points, 30.0)
	assert_eq(puff.mega.charge.earned, 0)


func test_the_meter_shows_progress_toward_the_current_cost() -> void:
	var charge: MegaCharge = MegaCharge.new(Kit.tuning())
	charge.spend()
	charge.fill(charge.cost() * 0.5)
	assert_almost_eq(charge.share(), 0.5, 0.0001)
	assert_false(charge.is_ready())
	charge.fill(charge.cost() * Kit.num("puff.mega.meter.ready_share") - charge.points)
	assert_true(charge.is_ready(), "almost full: the HUD pulses")


func test_a_landed_hit_drains_the_meter_but_a_shielded_one_does_not() -> void:
	var cost: float = Kit.num("puff.mega.meter.hit_cost")
	var warm: PuffModel = Kit.model(true)
	warm.mega.charge.fill(50.0)
	warm.hit()
	assert_eq(warm.mega.charge.points, 50.0 - cost, "a warm-up hit")
	var shielded: PuffModel = Kit.model()
	shielded.take_shield()
	shielded.mega.charge.fill(50.0)
	shielded.hit()
	assert_eq(shielded.mega.charge.points, 50.0)
	var caught: PuffModel = Kit.model()
	caught.mega.charge.fill(10.0)
	assert_true(caught.hit())
	assert_eq(caught.mega.charge.points, 0.0, "never below 0")


func test_the_meter_leaks_after_a_while_without_a_skilled_fill() -> void:
	var after: float = Kit.num("puff.mega.meter.leak_after_s")
	var rate: float = Kit.num("puff.mega.meter.leak_per_s")
	var puff: PuffModel = Kit.model()
	puff.mega.charge.fill(50.0)
	Kit.run(puff, false, false, after - 0.5)
	assert_eq(puff.mega.charge.points, 50.0)
	Kit.run(puff, false, false, 2.5)
	assert_almost_eq(puff.mega.charge.points, 50.0 - 2.0 * rate, rate * Kit.STEP * 2.0)
	Kit.run(puff, false, false, 50.0 / rate)
	assert_eq(puff.mega.charge.points, 0.0, "never below 0")


func test_an_overflow_trickle_does_not_hold_off_the_leak() -> void:
	var after: float = Kit.num("puff.mega.meter.leak_after_s")
	var rate: float = Kit.num("puff.mega.meter.leak_per_s")
	var puff: PuffModel = Kit.model()
	puff.mega.charge.fill(50.0)
	Kit.run(puff, false, false, after - 0.5)
	puff.oxygen.level = Kit.num("puff.gulp.overflow_at")
	puff.gulp_bubbles([puff.centre()] as Array[Vector2], PackedFloat32Array([8.0]), Kit.STEP)
	Kit.run(puff, false, false, 2.5)
	var want: float = 50.0 + _fill("overflow") - 2.0 * rate
	assert_almost_eq(puff.mega.charge.points, want, rate * Kit.STEP * 2.0)
