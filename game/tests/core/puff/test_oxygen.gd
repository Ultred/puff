extends GutTest
## O2 drains all the time, faster while puffing; at 0 Puff gasps, then faints.

const Kit := preload("res://tests/core/puff/puff_kit.gd")


func test_o2_drains_faster_while_puffing() -> void:
	var idle: PuffModel = Kit.model()
	var puffing: PuffModel = Kit.model()
	Kit.run(idle, false, false, 1.0)
	Kit.run(puffing, false, true, 1.0)
	var full: float = Kit.num("puff.oxygen.capacity")
	assert_almost_eq(full - idle.oxygen.level, Kit.num("puff.oxygen.drain_per_s"), 0.01)
	assert_gt(full - puffing.oxygen.level, (full - idle.oxygen.level) * 5.0)


func test_holding_full_still_drains_faster_than_idle() -> void:
	var held: PuffModel = Kit.model()
	Kit.run(held, false, true, 1.0)
	var before: float = held.oxygen.level
	Kit.run(held, false, true, 1.0)
	var per_s: float = Kit.num("puff.oxygen.drain_per_s") + Kit.num("puff.oxygen.full_hold_drain_per_s")
	assert_almost_eq(before - held.oxygen.level, per_s, 0.01)


func test_faints_after_gasping_at_zero() -> void:
	var puff: PuffModel = Kit.model()
	puff.oxygen.level = 1.0
	Kit.run(puff, false, false, 0.6)
	assert_eq(puff.oxygen.level, 0.0)
	assert_false(puff.is_over, "a moment to gasp first")
	var fainted: bool = Kit.run_until(puff, false, false, 3.0, func() -> bool: return puff.is_over)
	assert_true(fainted)
	assert_almost_eq(puff.oxygen.gasp, Kit.num("puff.oxygen.gasp_s"), Kit.STEP * 1.5)
	assert_eq(Kit.count(puff, Events.FAINT), 1)


func test_out_of_o2_cannot_puff_up() -> void:
	var puff: PuffModel = Kit.model()
	puff.oxygen.level = 0.0
	Kit.run(puff, false, true, 0.5)
	assert_eq(puff.size.amount, 0.0)


func test_a_gulp_saves_a_gasping_puff() -> void:
	var puff: PuffModel = Kit.model()
	puff.oxygen.level = 0.0
	Kit.run(puff, false, false, 1.0)
	puff.gulp_bubbles([puff.centre()] as Array[Vector2], PackedFloat32Array([8.0]), Kit.STEP)
	assert_eq(puff.oxygen.gasp, 0.0)
	assert_almost_eq(puff.oxygen.level, Kit.num("puff.gulp.o2"), 0.0001)
