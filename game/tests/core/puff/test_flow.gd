extends GutTest
## FLOW: short puffs let go in rhythm chain into levels; the top level is FEVER; FLOW fades without chains.

const Kit := preload("res://tests/core/puff/puff_kit.gd")


func test_rhythm_builds_flow_to_fever() -> void:
	var puff: PuffModel = Kit.model()
	Kit.rhythm(puff, 1)
	assert_eq(puff.flow.level, 0, "the first release has nothing to chain onto")
	Kit.rhythm(puff, 2)
	assert_eq(puff.flow.level, 2)
	Kit.rhythm(puff, 3)
	assert_eq(puff.flow.level, Kit.tuning().whole("puff.flow.max_level"))
	assert_eq(Kit.count(puff, Events.FEVER_START), 1)
	assert_true(puff.flow.is_fever())


func test_long_puffs_and_slow_releases_do_not_chain() -> void:
	var long_puffs: PuffModel = Kit.model()
	Kit.rhythm(long_puffs, 4, Kit.num("puff.flow.chain_puff_max_s") + 0.1, 0.3)
	assert_eq(long_puffs.flow.level, 0)
	var slow: PuffModel = Kit.model()
	Kit.rhythm(slow, 4, 0.38, Kit.num("puff.flow.chain_gap_s") + 0.1)
	assert_eq(slow.flow.level, 0)


func test_flow_makes_puff_faster() -> void:
	var puff: PuffModel = Kit.model()
	var plain: float = puff.flow.speed_factor()
	puff.flow.add()
	assert_almost_eq(puff.flow.speed_factor(), plain + Kit.num("puff.speed.flow_bonus"), 0.0001)


func test_fever_lasts_its_time() -> void:
	var puff: PuffModel = Kit.model()
	var started: bool = false
	for _i: int in 8:
		Kit.rhythm(puff, 1)
		started = puff.flow.is_fever()
		if started:
			break
	assert_true(started)
	var fever_left: float = puff.flow.fever
	var start: float = puff.time
	Kit.run_until(puff, false, false, 10.0, func() -> bool: return not puff.flow.is_fever())
	assert_almost_eq(puff.time - start, fever_left, Kit.STEP * 1.5)
	assert_gt(fever_left, Kit.num("puff.flow.fever_s") - 1.0, "FEVER was just switched on")
	assert_eq(Kit.count(puff, Events.FEVER_END), 1)


func test_flow_fades_one_level_at_a_time() -> void:
	var puff: PuffModel = Kit.model()
	for _i: int in 3:
		puff.flow.add()
		puff.flow.tick(Kit.num("puff.flow.cooldown_s"))
	puff.flow.add()
	assert_eq(puff.flow.level, 4)
	var hold: float = Kit.num("puff.flow.hold_s")
	Kit.run(puff, false, false, hold - 0.1)
	assert_eq(puff.flow.level, 4, "held while fresh")
	Kit.run(puff, false, false, 0.2)
	assert_eq(puff.flow.level, 3)
	Kit.run(puff, false, false, Kit.num("puff.flow.step_down_s"))
	assert_eq(puff.flow.level, 2)


func test_a_hit_loses_flow_and_fever() -> void:
	var puff: PuffModel = Kit.model(true)
	Kit.rhythm(puff, 6)
	assert_true(puff.flow.is_fever())
	puff.hit()
	assert_eq(puff.flow.level, 0)
	assert_false(puff.flow.is_fever())
	assert_eq(Kit.count(puff, Events.FLOW_LOST), 1)
	assert_eq(Kit.count(puff, Events.FEVER_END), 1, "a hit ends FEVER with its event")


func test_fever_starts_again_after_it_ends() -> void:
	var puff: PuffModel = Kit.model()
	Kit.rhythm(puff, 6)
	assert_true(puff.flow.is_fever())
	Kit.run_until(puff, false, false, 10.0, func() -> bool: return not puff.flow.is_fever())
	var again: bool = false
	for _i: int in 10:
		Kit.rhythm(puff, 1)
		again = Kit.count(puff, Events.FEVER_START) == 2
		if again:
			break
	assert_true(again, "climbing back to the top level starts a second FEVER")


func test_flow_steps_wait_out_a_cooldown() -> void:
	var flow: Flow = Kit.model().flow
	var cooldown: float = Kit.num("puff.flow.cooldown_s")
	flow.add()
	flow.add()
	assert_eq(flow.level, 1, "a second step at once is ignored")
	flow.tick(cooldown - Kit.STEP)
	flow.add()
	assert_eq(flow.level, 1)
	flow.tick(Kit.STEP * 2.0)
	flow.add()
	assert_eq(flow.level, 2)


func test_fever_adds_its_own_speed_bonus() -> void:
	var flow: Flow = Kit.model().flow
	flow.fever = 1.0
	assert_almost_eq(flow.speed_factor(), 1.0 + Kit.num("puff.speed.fever_bonus"), 0.0001)
