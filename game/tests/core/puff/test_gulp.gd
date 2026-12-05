extends GutTest
## A puffing Puff pulls nearby bubbles in, wider the bigger it is; gulps refill O2, and near full O2 a trickle into the Mega meter.

const Kit := preload("res://tests/core/puff/puff_kit.gd")


## A bubble straight ahead of the mouth, `gap` pixels away.
func _bubble_ahead(puff: PuffModel, gap: float) -> Array[Vector2]:
	var mouth_x: float = puff.centre().x + puff.size.radius * Kit.num("puff.gulp.mouth_radius_share")
	return [Vector2(mouth_x + gap, puff.swim.y)] as Array[Vector2]


func _pull_for(puff: PuffModel, bubble: Array[Vector2], puffing: bool, seconds: float) -> int:
	var radii: PackedFloat32Array = PackedFloat32Array([8.0])
	for _i: int in Kit.steps(seconds):
		puff.step(false, puffing, Kit.STEP)
		if not puff.gulp_bubbles(bubble, radii, Kit.STEP).is_empty():
			return 1
	return 0


func test_pull_reach_grows_with_size() -> void:
	var gulp: Gulp = Gulp.new(Kit.tuning())
	var base: float = Kit.num("puff.gulp.pull_base")
	assert_eq(gulp.reach(1.0, false, false), 0.0, "no pull unless puffing")
	assert_eq(gulp.reach(0.0, true, false), base)
	assert_eq(gulp.reach(1.0, true, false), base + Kit.num("puff.gulp.pull_per_size"))
	assert_eq(gulp.reach(0.0, false, true), gulp.reach(1.0, true, false), "Mega pulls like a full puff")


func test_a_big_puff_gulps_a_bubble_a_small_one_misses() -> void:
	var far: float = Kit.num("puff.gulp.pull_base") + 60.0
	var small: PuffModel = Kit.model()
	var small_bubble: Array[Vector2] = _bubble_ahead(small, far)
	small.step(false, true, Kit.STEP)
	var start: Vector2 = small_bubble[0]
	small.gulp_bubbles(small_bubble, PackedFloat32Array([8.0]), Kit.STEP)
	assert_eq(small_bubble[0], start, "out of a small puff's reach")
	var big: PuffModel = Kit.model()
	Kit.run(big, false, true, 0.7)
	var big_bubble: Array[Vector2] = _bubble_ahead(big, far)
	assert_eq(_pull_for(big, big_bubble, true, 0.5), 1)
	assert_eq(Kit.count(big, Events.GULP), 1)


func test_not_puffing_pulls_nothing() -> void:
	var puff: PuffModel = Kit.model()
	var bubble: Array[Vector2] = _bubble_ahead(puff, 60.0)
	var start: Vector2 = bubble[0]
	puff.step(false, false, Kit.STEP)
	puff.gulp_bubbles(bubble, PackedFloat32Array([8.0]), Kit.STEP)
	assert_eq(bubble[0], start)


func test_gulp_refills_o2() -> void:
	var puff: PuffModel = Kit.model()
	puff.oxygen.level = 50.0
	puff.gulp_bubbles([puff.centre()] as Array[Vector2], PackedFloat32Array([8.0]), Kit.STEP)
	assert_almost_eq(puff.oxygen.level, 50.0 + Kit.num("puff.gulp.o2"), 0.0001)
	assert_eq(puff.mega.charge.points, 0.0)


func test_overflow_only_trickles_into_the_mega_meter() -> void:
	var puff: PuffModel = Kit.model()
	puff.oxygen.level = Kit.num("puff.gulp.overflow_at")
	puff.gulp_bubbles([puff.centre()] as Array[Vector2], PackedFloat32Array([8.0]), Kit.STEP)
	assert_eq(puff.oxygen.level, Kit.num("puff.oxygen.capacity"))
	assert_eq(puff.mega.charge.points, Kit.num("puff.mega.meter.fill.overflow"))
	assert_true(puff.events.back()[&"overflow"])


func test_quick_gulps_climb_the_scale() -> void:
	var puff: PuffModel = Kit.model()
	var radii: PackedFloat32Array = PackedFloat32Array([8.0, 8.0, 8.0])
	puff.gulp_bubbles([puff.centre(), puff.centre(), puff.centre()] as Array[Vector2], radii, Kit.STEP)
	assert_eq(puff.events.back()[&"note"], 2)
	Kit.run(puff, false, false, Kit.num("puff.gulp.note_window_s") + 0.1)
	puff.gulp_bubbles([puff.centre()] as Array[Vector2], PackedFloat32Array([8.0]), Kit.STEP)
	assert_eq(puff.events.back()[&"note"], 0, "a pause starts the scale again")
