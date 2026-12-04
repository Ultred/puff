extends GutTest
## Bubbles are placed ahead of Puff the same way for the same seed, and leave when gulped or passed.

const Kit := preload("res://tests/core/puff/puff_kit.gd")


func _stream(seed_value: int) -> BubbleStream:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return BubbleStream.new(Kit.tuning(), rng)


func _walk(stream: BubbleStream, to: float) -> void:
	var step: float = Kit.num("field.width") * 0.25
	var at: float = 0.0
	while at < to:
		at += step
		stream.advance(at)


func test_the_same_seed_places_the_same_bubbles() -> void:
	var a: BubbleStream = _stream(7)
	var b: BubbleStream = _stream(7)
	_walk(a, 20000.0)
	_walk(b, 20000.0)
	assert_eq(a.positions, b.positions)
	assert_eq(a.radii, b.radii)


func test_another_seed_places_them_elsewhere() -> void:
	var a: BubbleStream = _stream(7)
	var b: BubbleStream = _stream(8)
	_walk(a, 20000.0)
	_walk(b, 20000.0)
	assert_ne(a.positions, b.positions)


func test_the_screen_ahead_is_always_filled() -> void:
	var stream: BubbleStream = _stream(1)
	var ahead: float = Kit.num("bubbles.spawn_ahead_px")
	for distance: float in [0.0, 5000.0, 50000.0]:
		stream.advance(distance)
		var furthest: float = -INF
		for p: Vector2 in stream.positions:
			furthest = maxf(furthest, p.x)
		assert_gt(furthest + Kit.num("bubbles.set_gap_max"), distance + ahead, "bubbles reach past the spawn edge")


func test_the_first_set_waits_at_mid_height_ahead_of_puff() -> void:
	var stream: BubbleStream = _stream(3)
	stream.advance(0.0)
	assert_eq(stream.positions[0], Vector2(Kit.num("bubbles.first_x"), Kit.num("bubbles.first_y")))


func test_bubbles_stay_in_the_swim_band_and_size_range() -> void:
	var stream: BubbleStream = _stream(5)
	_walk(stream, 40000.0)
	var wave: float = Kit.num("bubbles.wave_px")
	for i: int in stream.positions.size():
		assert_between(stream.positions[i].y, Kit.num("bubbles.y_min") - wave, Kit.num("bubbles.y_max") + wave)
		assert_between(stream.radii[i], Kit.num("bubbles.radius_min"), Kit.num("bubbles.radius_max"))


func test_passed_bubbles_are_dropped() -> void:
	var stream: BubbleStream = _stream(2)
	_walk(stream, 30000.0)
	var behind: float = Kit.num("bubbles.drop_behind_px")
	for p: Vector2 in stream.positions:
		assert_gte(p.x - 30000.0, -behind)


func test_gulped_bubbles_are_removed_and_the_rest_keep_their_sizes() -> void:
	var stream: BubbleStream = _stream(4)
	stream.advance(0.0)
	var count: int = stream.positions.size()
	var kept: Vector2 = stream.positions[1]
	var kept_radius: float = stream.radii[1]
	stream.remove(PackedInt32Array([2, 0]))
	assert_eq(stream.positions.size(), count - 2)
	assert_eq(stream.radii.size(), count - 2)
	assert_eq(stream.positions[0], kept)
	assert_eq(stream.radii[0], kept_radius)


func test_puff_gulps_a_bubble_from_the_stream() -> void:
	var puff: PuffModel = Kit.model()
	var stream: BubbleStream = _stream(6)
	stream.advance(0.0)
	stream.positions[0] = puff.centre()
	var before: int = stream.positions.size()
	stream.remove(puff.gulp_bubbles(stream.positions, stream.radii, Kit.STEP))
	assert_lt(stream.positions.size(), before)
	assert_eq(Kit.count(puff, Events.GULP), before - stream.positions.size())
