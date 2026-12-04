extends GutTest
## The prototype's score: a metre a point, a bonus for going fast, and awards raised by FLOW.

const Kit := preload("res://tests/core/puff/puff_kit.gd")

var _puff: PuffModel
var _score: Score


func before_each() -> void:
	_puff = Kit.model()
	_score = Score.new(Kit.tuning())


func test_going_fast_earns_points_every_second() -> void:
	_puff.boost.multiplier = 2.0
	_score.tick(_puff, 1.0)
	assert_almost_eq(_score.bonus, (2.0 - 1.0) * Kit.num("score.fast_points_per_s"), 0.0001)


func test_cruising_at_or_under_the_fast_line_earns_nothing() -> void:
	_puff.boost.multiplier = Kit.num("score.fast_above_mul")
	_score.tick(_puff, 1.0)
	assert_eq(_score.bonus, 0.0)


func test_the_score_is_metres_plus_the_bonus() -> void:
	_score.add(7.6)
	assert_eq(_score.value(Kit.num("score.px_per_metre") * 100.0 + 5.0), 107)
	assert_eq(_score.metres(Kit.num("score.px_per_metre") * 100.0 + 5.0), 100)


func test_flow_raises_an_award_by_half_per_level() -> void:
	_puff.flow.level = 2
	assert_eq(_score.award(4.0, _puff), 8)
	_puff.flow.level = 3
	assert_eq(_score.award(5.0, _puff), 13)
	assert_eq(_score.bonus, 21.0)


func test_an_award_steps_flow_only_when_fast_or_in_mega() -> void:
	_score.award(5.0, _puff)
	assert_eq(_puff.flow.level, 0, "a slow award leaves FLOW alone")
	_puff.boost.multiplier = 1.8
	_score.award(5.0, _puff)
	assert_eq(_puff.flow.level, 1)
	var mega: PuffModel = Kit.model()
	mega.start_mega()
	_score.award(5.0, mega)
	assert_eq(mega.flow.level, 1)


func test_a_full_set_pays_flow_raised_points_and_always_steps_flow() -> void:
	_puff.flow.level = 2
	assert_eq(_score.full_set(_puff), roundi(Kit.num("score.full_set_points") * 2.0))
	assert_eq(_puff.flow.level, 3)


func test_trail_points_ignore_flow() -> void:
	_puff.flow.level = 4
	_score.add(2.0)
	assert_eq(_score.bonus, 2.0)
	assert_eq(_puff.flow.level, 4)


func test_a_finished_run_earns_no_more_speed_points() -> void:
	_puff.boost.multiplier = 2.0
	_puff.is_over = true
	_score.tick(_puff, 1.0)
	assert_eq(_score.bonus, 0.0)
