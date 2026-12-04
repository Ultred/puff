extends GutTest
## Warm-up: early hits cost O2 instead of the run, with a moment of safety after, and Puff can't faint.

const Kit := preload("res://tests/core/puff/puff_kit.gd")


func test_a_warm_up_hit_costs_o2_not_the_run() -> void:
	var puff: PuffModel = Kit.model(true)
	Kit.run(puff, false, false, 1.0)
	var before: float = puff.oxygen.level
	assert_false(puff.hit())
	assert_false(puff.is_over)
	assert_almost_eq(puff.oxygen.level, before - Kit.num("puff.warm_up.hit_cost"), 0.0001)
	assert_eq(Kit.count(puff, Events.HURT), 1)
	puff.hit()
	assert_eq(Kit.count(puff, Events.HURT), 1, "safe for a moment after a hit")
	Kit.run(puff, false, false, Kit.num("puff.warm_up.invulnerable_s") + 0.05)
	puff.hit()
	assert_eq(Kit.count(puff, Events.HURT), 2)


func test_cannot_faint_during_warm_up() -> void:
	var puff: PuffModel = Kit.model(true)
	puff.oxygen.level = 1.0
	Kit.run(puff, false, true, 10.0)
	assert_false(puff.is_over)
	assert_gte(puff.oxygen.level, Kit.num("puff.warm_up.o2_floor"))


func test_after_warm_up_a_hit_ends_the_run() -> void:
	var puff: PuffModel = Kit.model(true)
	Kit.run(puff, false, false, Kit.num("puff.warm_up.duration_s") + 0.1)
	assert_true(puff.hit())
	assert_true(puff.is_over)
	assert_eq(Kit.count(puff, Events.CAUGHT), 1)


func test_warm_up_switched_off_gives_no_grace() -> void:
	var puff: PuffModel = Kit.model(false)
	puff.step(false, false, Kit.STEP)
	assert_true(puff.hit())


func test_a_shield_saves_one_hit() -> void:
	var puff: PuffModel = Kit.model(false)
	puff.has_shield = true
	assert_false(puff.hit())
	assert_eq(Kit.count(puff, Events.SHIELD_SAVED), 1)
	assert_true(puff.hit())


func test_a_warm_up_hit_never_takes_o2_below_its_floor() -> void:
	var puff: PuffModel = Kit.model(true)
	puff.step(false, false, Kit.STEP)
	puff.oxygen.level = Kit.num("puff.warm_up.hit_cost") * 0.5
	puff.hit()
	assert_eq(puff.oxygen.level, Kit.num("puff.warm_up.hit_o2_min"))


func test_warm_up_takes_the_hit_before_the_shield() -> void:
	var puff: PuffModel = Kit.model(true)
	puff.has_shield = true
	puff.step(false, false, Kit.STEP)
	assert_false(puff.hit())
	assert_true(puff.has_shield, "the shield is kept for later")
	assert_eq(Kit.count(puff, Events.SHIELD_SAVED), 0)
	assert_eq(Kit.count(puff, Events.HURT), 1)
