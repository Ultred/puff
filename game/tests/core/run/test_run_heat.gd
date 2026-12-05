extends GutTest
## The difficulty ramp: cold through the opening, hot later; a hot run's faster hazards still warn in time.

const Kit := preload("res://tests/core/hazards/hazard_kit.gd")


func test_the_run_is_cold_through_the_opening_and_hot_later() -> void:
	var from: float = Kit.num("generator.heat.from_px")
	var over: float = Kit.num("generator.heat.over_px")
	assert_eq(RunHeat.at(Kit.tuning(), 0.0), 0.0)
	assert_eq(RunHeat.at(Kit.tuning(), from), 0.0)
	assert_almost_eq(RunHeat.at(Kit.tuning(), from + over * 0.5), 0.5, 0.0001)
	assert_eq(RunHeat.at(Kit.tuning(), from + over * 3.0), 1.0)


func test_a_hot_shark_is_faster_but_still_warns_its_time_ahead() -> void:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff(450.0)
	Kit.set_size(puff, 0.0)
	puff.distance = Kit.num("generator.heat.from_px") + Kit.num("generator.heat.over_px")
	var speed: float = 1800.0
	var shark: Hazard = Kit.place(field, &"shark", puff, speed * 3.0 + 800.0, {"y": 250.0})
	var lead: float = Kit.warning_lead(puff, field, shark, 5.0, speed)
	var hot_speed: float = Kit.num("hazards.kinds.shark.swim_speed") * (1.0 + Kit.num("hazards.kinds.shark.heat_swim_share"))
	assert_almost_eq(shark.closing_speed(), hot_speed, 0.01, "it swims at its hot speed")
	assert_gte(lead, shark.warn_ahead_s() - Kit.STEP)


func test_a_hot_clam_closes_tighter_but_never_below_its_floor() -> void:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff(280.0)
	puff.distance = Kit.num("generator.heat.from_px") + Kit.num("generator.heat.over_px")
	var clam: GiantClam = Kit.place(field, &"clam", puff, 1100.0, {"cy": 280.0, "min_gap": 56.0}) as GiantClam
	Kit.glide(puff, field, 0.1, 345.0)
	assert_eq(clam.min_gap, maxf(Kit.num("hazards.kinds.clam.heat_min_gap_floor"), 56.0 - Kit.num("hazards.kinds.clam.heat_min_gap_cut")))
	assert_gt(clam.min_gap, 2.0 * Kit.num("puff.size.small_radius") * Kit.num("hazards.kinds.clam.fit_share"), "a small Puff fits")
