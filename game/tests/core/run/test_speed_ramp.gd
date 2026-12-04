extends GutTest
## The base run speed rises with distance and stops at its ceiling.

const Kit := preload("res://tests/core/puff/puff_kit.gd")


func test_base_speed_ramps_with_distance_to_a_ceiling() -> void:
	var ramp: SpeedRamp = SpeedRamp.new(Kit.tuning())
	assert_eq(ramp.at(0.0), Kit.num("field.base_scroll_speed"))
	assert_gt(ramp.at(10000.0), ramp.at(0.0))
	assert_eq(ramp.at(1.0e7), Kit.num("puff.speed.ramp_max"))
