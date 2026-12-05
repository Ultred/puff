extends GutTest
## Each power-up does its one job when Puff touches it.

const Kit := preload("res://tests/core/puff/puff_kit.gd")

var _puff: PuffModel
var _stats: RunStats
var _score: Score


func before_each() -> void:
	_puff = Kit.model()
	_stats = RunStats.new()
	_score = Score.new(Kit.tuning())


func _take(kind: StringName) -> bool:
	var pickup: Pickup = PickupRegistry.make(Kit.tuning(), kind, _puff.centre())
	return pickup.try_take(_puff, _score, _stats)


func test_the_o2_tank_fills_o2_to_the_top() -> void:
	_puff.oxygen.level = 12.0
	assert_true(_take(&"o2_tank"))
	assert_eq(_puff.oxygen.level, _puff.oxygen.capacity)


func test_the_shield_saves_exactly_one_hit_and_is_used_up() -> void:
	assert_true(_take(&"shield"))
	assert_true(_puff.has_shield)
	assert_false(_puff.hit(), "the shield takes the first hit")
	assert_false(_puff.has_shield)
	assert_eq(Kit.count(_puff, Events.SHIELD_SAVED), 1)
	assert_true(_puff.hit(), "the second hit ends the run")


func test_a_second_shield_does_not_stack_but_refreshes_with_a_bonus() -> void:
	assert_true(_take(&"shield"))
	assert_eq(_score.bonus, 0.0, "the first shield pays nothing")
	assert_eq(Kit.count(_puff, Events.SHIELD_BONUS), 0)
	assert_true(_take(&"shield"))
	assert_eq(Kit.count(_puff, Events.SHIELD_UP), 2, "the bubble refreshes")
	assert_eq(Kit.count(_puff, Events.SHIELD_BONUS), 1)
	assert_eq(_score.bonus, Kit.num("pickups.kinds.shield.bonus_points"), "flat points, not raised by FLOW")
	assert_false(_puff.hit())
	assert_true(_puff.hit(), "two shields still save only one hit")


func test_mega_smashes_through_without_using_the_shield() -> void:
	assert_true(_take(&"shield"))
	_puff.start_mega()
	assert_false(_puff.hit())
	assert_true(_puff.has_shield, "Mega used the shield up")
	assert_eq(Kit.count(_puff, Events.SHIELD_SAVED), 0)


func test_the_mega_power_up_starts_mega_and_counts_as_a_mega() -> void:
	assert_true(_take(&"mega"))
	assert_true(_puff.mega.is_active())
	_stats.read_events(_puff.drain_events())
	assert_eq(_stats.count(RunStats.MEGAS), 1)


func test_power_ups_are_touched_not_taken_from_afar() -> void:
	var tank: Pickup = PickupRegistry.make(Kit.tuning(), &"o2_tank", _puff.centre() + Vector2(0.0, 150.0))
	_puff.oxygen.level = 12.0
	assert_false(tank.try_take(_puff, Score.new(Kit.tuning()), _stats))
	assert_eq(_puff.oxygen.level, 12.0)
