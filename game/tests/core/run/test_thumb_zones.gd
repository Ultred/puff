extends GutTest


func test_left_half_swims_and_right_half_puffs() -> void:
	assert_eq(ThumbZones.side_at(100.0, 960.0, false), ThumbZones.Side.SWIM)
	assert_eq(ThumbZones.side_at(800.0, 960.0, false), ThumbZones.Side.PUFF)


func test_swap_sides_mirrors_the_halves() -> void:
	assert_eq(ThumbZones.side_at(100.0, 960.0, true), ThumbZones.Side.PUFF)
	assert_eq(ThumbZones.side_at(800.0, 960.0, true), ThumbZones.Side.SWIM)


func test_the_middle_belongs_to_the_right_half() -> void:
	assert_eq(ThumbZones.side_at(480.0, 960.0, false), ThumbZones.Side.PUFF)


func test_zones_follow_the_width_not_960() -> void:
	assert_eq(ThumbZones.side_at(900.0, 2000.0, false), ThumbZones.Side.SWIM)
