extends GutTest
## Trail pearls, clam pearls and buried pearls pay out the prototype's points and count as pearls.

const Kit := preload("res://tests/core/puff/puff_kit.gd")

var _puff: PuffModel
var _score: Score
var _stats: RunStats


func before_each() -> void:
	_puff = Kit.model()
	_score = Score.new(Kit.tuning())
	_stats = RunStats.new()


func _make(kind: StringName, at: Vector2) -> Pickup:
	return PickupRegistry.make(Kit.tuning(), kind, at)


func _take(pickup: Pickup) -> bool:
	return pickup.try_take(_puff, _score, _stats)


func test_each_trail_pearl_gives_two_points_whatever_the_flow() -> void:
	_puff.flow.level = 3
	for i: int in 4:
		assert_true(_take(_make(&"pearl", _puff.centre())))
	assert_eq(_score.bonus, 8.0)
	assert_eq(_stats.count(RunStats.PEARLS), 4)


func test_a_trail_pearl_out_of_reach_stays_and_is_taken_only_once() -> void:
	var pearl: Pickup = _make(&"pearl", _puff.centre() + Vector2(0.0, _puff.size.radius + 40.0))
	assert_false(_take(pearl))
	pearl.position = _puff.centre()
	assert_true(_take(pearl))
	assert_false(_take(pearl))
	assert_eq(_stats.count(RunStats.PEARLS), 1)


func test_the_clam_pearl_is_earned_by_getting_through() -> void:
	var pearl: Pickup = _make(&"clam_pearl", _puff.centre() + Vector2(10.0, 0.0))
	assert_false(_take(pearl), "not yet through the clam")
	_puff.distance += 70.0
	assert_true(_take(pearl))
	assert_eq(_score.bonus, 4.0)
	assert_eq(_stats.count(RunStats.PEARLS), 1)
	assert_eq(_stats.count(RunStats.ESCAPES), 1)


func test_a_clam_pearl_lost_to_the_clam_never_pays() -> void:
	var pearl: Pickup = _make(&"clam_pearl", _puff.centre())
	pearl.lose()
	_puff.distance += 500.0
	assert_false(_take(pearl))
	assert_eq(_stats.count(RunStats.PEARLS), 0)


func _buried_under_puff(height: float) -> Pickup:
	var floor_y: float = Kit.num("field.floor_y")
	_puff.swim.y = floor_y - _puff.size.radius - height
	return _make(&"buried_pearl", Vector2(_puff.centre().x + 20.0, floor_y))


func test_a_buried_pearl_is_found_only_by_boosting_low_over_it() -> void:
	var pearl: Pickup = _buried_under_puff(40.0)
	assert_false(_take(pearl), "swimming low without a jet finds nothing")
	_puff.boost.jet = 0.5
	assert_true(_take(pearl))
	assert_eq(_score.bonus, 8.0)
	assert_eq(_stats.count(RunStats.PEARLS), 1)


func test_boosting_high_above_the_glitter_finds_nothing() -> void:
	var pearl: Pickup = _buried_under_puff(110.0)
	_puff.boost.jet = 1.0
	assert_false(_take(pearl))


func test_boosting_low_but_past_the_glitter_finds_nothing() -> void:
	var pearl: Pickup = _buried_under_puff(40.0)
	pearl.position.x += 60.0
	_puff.boost.jet = 1.0
	assert_false(_take(pearl))


func test_a_let_go_mega_digs_up_a_buried_pearl_but_a_held_one_does_not() -> void:
	var pearl: Pickup = _buried_under_puff(40.0)
	_puff.start_mega()
	_puff.puffing = true
	assert_false(_take(pearl))
	_puff.puffing = false
	assert_true(_take(pearl))
