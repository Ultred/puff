extends GutTest
## Puffing grows Puff and slows it; letting go shrinks it; small is fast.

const Kit := preload("res://tests/core/puff/puff_kit.gd")


func test_size_grows_while_puffing_and_shrinks_on_release() -> void:
	var puff: PuffModel = Kit.model()
	Kit.run(puff, false, true, 0.2)
	var early: float = puff.size.amount
	assert_gt(early, 0.0, "puffing starts to grow")
	Kit.run(puff, false, true, 0.2)
	assert_gt(puff.size.amount, early, "keeps growing while held")
	Kit.run(puff, false, true, 1.0)
	assert_eq(puff.size.amount, 1.0, "stops at fully puffed")
	assert_gt(puff.size.radius, Kit.num("puff.size.big_radius"), "the radius follows")
	assert_true(puff.is_big())
	Kit.run(puff, false, false, 0.2)
	assert_lt(puff.size.amount, 1.0, "letting go shrinks")
	Kit.run(puff, false, false, 2.0)
	assert_eq(puff.size.amount, 0.0, "back to tiny")
	assert_true(puff.is_small())


func test_small_is_faster_than_big() -> void:
	var small: PuffModel = Kit.model()
	var big: PuffModel = Kit.model()
	Kit.run(small, false, false, 3.0)
	Kit.run(big, false, true, 3.0)
	assert_gt(small.speed, big.speed * 2.0)
	assert_almost_eq(small.boost.multiplier, Kit.num("puff.speed.small_mul"), 0.01)
	assert_almost_eq(big.boost.multiplier, Kit.num("puff.speed.big_mul"), 0.01)


func test_big_puff_rises_slower() -> void:
	var small: PuffModel = Kit.model()
	var big: PuffModel = Kit.model()
	big.size.fill()
	var start: float = small.swim.y
	Kit.run(small, true, false, 0.15)
	Kit.run(big, true, true, 0.15)
	assert_gt(start - small.swim.y, start - big.swim.y)
	assert_gt(start - big.swim.y, 0.0, "a big Puff still rises")


func test_puff_stays_between_surface_and_floor() -> void:
	var puff: PuffModel = Kit.model()
	puff.floor_y = Kit.num("field.floor_y")
	Kit.run(puff, true, false, 3.0)
	var top: float = (
		Kit.num("field.surface_y") + Kit.num("puff.swim.surface_gap")
		+ puff.size.radius * Kit.num("puff.swim.surface_radius_share")
	)
	assert_almost_eq(puff.swim.y, top, 0.01, "held at the surface limit")
	Kit.run(puff, false, false, 5.0)
	var bottom: float = (
		puff.floor_y - puff.size.radius * Kit.num("puff.swim.floor_radius_share") - Kit.num("puff.swim.floor_gap")
	)
	assert_lte(puff.swim.y, bottom)
	assert_almost_eq(puff.swim.y, bottom, 1.0, "resting on the floor")


func test_a_fast_landing_thuds_and_bounces() -> void:
	var puff: PuffModel = Kit.model()
	puff.floor_y = Kit.num("field.floor_y")
	var landed: bool = Kit.run_until(puff, false, true, 5.0, func() -> bool: return Kit.count(puff, Events.THUD) > 0)
	assert_true(landed, "a big Puff sinking from mid-water lands hard enough to thud")
	assert_lt(puff.swim.vy, 0.0, "it bounces back up")
