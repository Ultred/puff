extends GutTest
## Letting go turns the released air into a forward jet, under the speed cap.

const Kit := preload("res://tests/core/puff/puff_kit.gd")


func test_jet_is_proportional_to_released_air() -> void:
	var boost: Boost = Boost.new(Kit.tuning(), [] as Array[Dictionary])
	boost.add_release(0.2, 0)
	var little: float = boost.jet
	assert_almost_eq(little, 0.2 * Kit.num("puff.jet.per_air"), 0.0001)
	boost.clear_jet()
	boost.add_release(0.4, 0)
	assert_almost_eq(boost.jet, little * 2.0, 0.0001)
	boost.clear_jet()
	boost.add_release(0.2, 2)
	assert_gt(boost.jet, little, "FLOW makes the same air push harder")


func test_bigger_puff_gives_a_bigger_boost() -> void:
	var half: PuffModel = Kit.model()
	var full: PuffModel = Kit.model()
	Kit.run(half, false, true, 0.2)
	Kit.run(full, false, true, 0.7)
	var read_half: Callable = func() -> float: return half.boost.jet
	var read_full: Callable = func() -> float: return full.boost.jet
	var half_jet: float = Kit.run_max(half, false, false, 1.0, read_half)
	var full_jet: float = Kit.run_max(full, false, false, 1.0, read_full)
	assert_gt(half_jet, 0.0)
	assert_gt(full_jet, half_jet * 1.5)
	assert_lte(full_jet, Kit.num("puff.jet.max") + 0.0001, "the jet has a ceiling")
	assert_eq(Kit.count(full, Events.BOOST), 1)


func test_jet_fades_and_speed_settles() -> void:
	var puff: PuffModel = Kit.model()
	Kit.run(puff, false, true, 0.7)
	Kit.run(puff, false, false, 4.0)
	assert_eq(puff.boost.jet, 0.0)
	assert_almost_eq(puff.boost.multiplier, Kit.num("puff.speed.small_mul"), 0.02)


func test_speed_is_capped() -> void:
	var boost: Boost = Boost.new(Kit.tuning(), [] as Array[Dictionary])
	boost.jet = Kit.num("puff.jet.max")
	var cap: float = Kit.num("puff.jet.speed_cap")
	assert_eq(boost.target(Kit.num("puff.speed.small_mul"), 0), cap)
	assert_eq(boost.target(Kit.num("puff.speed.small_mul"), 3), cap + 3.0 * Kit.num("puff.jet.speed_cap_per_flow"))
	var puff: PuffModel = Kit.model()
	Kit.run(puff, false, true, 0.7)
	var read: Callable = func() -> float: return puff.boost.multiplier
	var top: float = Kit.run_max(puff, false, false, 1.5, read)
	assert_gt(top, Kit.num("puff.speed.small_mul"), "a full release boosts past small speed")
	assert_lte(top, cap + 0.0001)


func test_a_chained_release_kicks_the_jet() -> void:
	var boost: Boost = Boost.new(Kit.tuning(), [] as Array[Dictionary])
	boost.add_chain_kick(0)
	assert_almost_eq(boost.jet, Kit.num("puff.jet.chain_kick"), 0.0001)


func test_the_jet_ceiling_grows_with_flow() -> void:
	var boost: Boost = Boost.new(Kit.tuning(), [] as Array[Dictionary])
	boost.add_release(10.0, 0)
	assert_almost_eq(boost.jet, Kit.num("puff.jet.max"), 0.0001)
	boost.add_release(10.0, 3)
	assert_almost_eq(boost.jet, Kit.num("puff.jet.max") + 3.0 * Kit.num("puff.jet.max_per_flow"), 0.0001)


func test_the_jet_fades_faster_while_puffing() -> void:
	var puffing: Boost = Boost.new(Kit.tuning(), [] as Array[Dictionary])
	var let_go: Boost = Boost.new(Kit.tuning(), [] as Array[Dictionary])
	puffing.jet = 1.0
	let_go.jet = 1.0
	puffing.decay(true, 0.1)
	let_go.decay(false, 0.1)
	assert_almost_eq(1.0 - puffing.jet, 0.1 * Kit.num("puff.jet.decay_puffing_per_s"), 0.0001)
	assert_almost_eq(1.0 - let_go.jet, 0.1 * Kit.num("puff.jet.decay_per_s"), 0.0001)
	assert_lt(puffing.jet, let_go.jet)


func test_speed_eases_up_faster_than_down() -> void:
	var rising: Boost = Boost.new(Kit.tuning(), [] as Array[Dictionary])
	var falling: Boost = Boost.new(Kit.tuning(), [] as Array[Dictionary])
	rising.multiplier = 1.0
	falling.multiplier = 2.0
	rising.ease_toward(2.0, Kit.STEP)
	falling.ease_toward(1.0, Kit.STEP)
	assert_gt(rising.multiplier - 1.0, 2.0 - falling.multiplier)
