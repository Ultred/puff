extends GutTest
## Bubble sets go where the generator's requests say, the same way for the same seed, and leave when gulped or passed.

const Kit := preload("res://tests/core/puff/puff_kit.gd")
const SET_GAP := 1400.0


func _stream(seed_value: int) -> BubbleStream:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return BubbleStream.new(Kit.tuning(), rng)


func _feed(stream: BubbleStream, sets: int) -> void:
	for i: int in sets:
		stream.add_set({"kind": "bubble", "x": 1000.0 + i * SET_GAP, "formation": "pick"})


func test_the_same_seed_places_the_same_bubbles() -> void:
	var a: BubbleStream = _stream(7)
	var b: BubbleStream = _stream(7)
	_feed(a, 15)
	_feed(b, 15)
	assert_eq(a.positions, b.positions)
	assert_eq(a.radii, b.radii)


func test_another_seed_places_them_elsewhere() -> void:
	var a: BubbleStream = _stream(7)
	var b: BubbleStream = _stream(8)
	_feed(a, 15)
	_feed(b, 15)
	assert_ne(a.positions, b.positions)


func test_a_set_takes_the_shape_and_height_of_its_request() -> void:
	var stream: BubbleStream = _stream(3)
	stream.add_set({"kind": "bubble", "x": 900.0, "y": 250.0, "formation": "line"})
	assert_gt(stream.positions.size(), 3)
	assert_eq(stream.positions[0].x, 900.0)
	for p: Vector2 in stream.positions:
		assert_eq(p.y, 250.0, "a line at the asked height")


func test_bubbles_stay_in_the_swim_band_and_size_range() -> void:
	var stream: BubbleStream = _stream(5)
	_feed(stream, 30)
	for i: int in stream.positions.size():
		assert_between(stream.positions[i].y, Kit.num("formations.band.top_px"), Kit.num("formations.band.bottom_px"))
		assert_between(stream.radii[i], Kit.num("bubbles.radius_min"), Kit.num("bubbles.radius_max"))


func test_sets_come_in_more_than_one_shape() -> void:
	var stream: BubbleStream = _stream(8)
	_feed(stream, 30)
	var sizes: Dictionary = {}
	for id: int in stream.set_ids:
		sizes[id] = sizes.get(id, 0) + 1
	var distinct: Dictionary = {}
	for id: int in sizes:
		distinct[sizes[id]] = true
	assert_gt(distinct.size(), 1, "every set had the same number of bubbles")


func _first_set(stream: BubbleStream) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for i: int in stream.set_ids.size():
		if stream.set_ids[i] == 0:
			out.append(i)
	return out


func test_gulping_a_whole_set_finishes_it_once() -> void:
	var stream: BubbleStream = _stream(4)
	_feed(stream, 2)
	var first: PackedInt32Array = _first_set(stream)
	stream.remove(first.slice(1))
	assert_eq(stream.take_finished_sets(), 0, "one bubble is still out")
	stream.remove(_first_set(stream))
	assert_eq(stream.take_finished_sets(), 1)
	assert_eq(stream.take_finished_sets(), 0)


func test_a_set_with_a_bubble_left_behind_can_not_be_finished() -> void:
	var stream: BubbleStream = _stream(4)
	_feed(stream, 2)
	var first: PackedInt32Array = _first_set(stream)
	stream.remove(first.slice(0, first.size() - 1))
	stream.drop_passed(1000.0 + SET_GAP)
	assert_eq(stream.take_finished_sets(), 0)


func test_passed_bubbles_are_dropped() -> void:
	var stream: BubbleStream = _stream(2)
	_feed(stream, 20)
	stream.drop_passed(15000.0)
	var behind: float = Kit.num("field.drop_behind_px")
	assert_gt(stream.positions.size(), 0, "the sets ahead stay")
	for p: Vector2 in stream.positions:
		assert_gte(p.x - 15000.0, -behind)


func test_gulped_bubbles_are_removed_and_the_rest_keep_their_sizes() -> void:
	var stream: BubbleStream = _stream(4)
	_feed(stream, 1)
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
	_feed(stream, 1)
	stream.positions[0] = puff.centre()
	var before: int = stream.positions.size()
	stream.remove(puff.gulp_bubbles(stream.positions, stream.radii, Kit.STEP))
	assert_lt(stream.positions.size(), before)
	assert_eq(Kit.count(puff, Events.GULP), before - stream.positions.size())
