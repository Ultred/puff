extends GutTest
## The moray's reach zone warns 1.1 s the first time and 0.75 s after; half a puff bonks it, boosting past or
## swimming above beats it, and a small Puff in its reach is bitten.

const Kit := preload("res://tests/core/hazards/hazard_kit.gd")
const SPEED: float = 345.0


## A Puff of a fixed size gliding past an eel at `at_y`.
func _glide_past(amount: float, at_y: float, speed: float = SPEED) -> Array[Dictionary]:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff(at_y)
	Kit.set_size(puff, amount)
	Kit.place(field, &"moray", puff, 900.0)
	return Kit.glide(puff, field, 5.0, speed)


func test_the_first_warning_is_longer_than_the_next() -> void:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff(140.0)
	var first: Hazard = Kit.place(field, &"moray", puff, 900.0)
	var first_lead: float = Kit.warning_lead(puff, field, first, 5.0, SPEED)
	var second: Hazard = Kit.place(field, &"moray", puff, 900.0)
	var second_lead: float = Kit.warning_lead(puff, field, second, 5.0, SPEED)
	assert_almost_eq(first_lead, Kit.num("hazards.kinds.moray.first_warn_s"), Kit.STEP * 2.0)
	assert_almost_eq(second_lead, Kit.num("hazards.kinds.moray.warn_s"), Kit.STEP * 2.0)


func test_half_a_puff_bonks_it() -> void:
	var events: Array[Dictionary] = _glide_past(0.4, 380.0)
	assert_eq(Kit.hits(events), 0)
	assert_eq(Kit.count(events, Events.HAZARD_BEATEN, &"bonk"), 1)


func test_a_small_puff_in_its_reach_is_bitten() -> void:
	var events: Array[Dictionary] = _glide_past(0.25, 380.0)
	assert_eq(Kit.hits(events), 1)


func test_swimming_above_its_reach_dodges_it() -> void:
	var events: Array[Dictionary] = _glide_past(0.0, 200.0)
	assert_eq(Kit.hits(events), 0)
	assert_eq(Kit.count(events, Events.HAZARD_BEATEN, &"dodged"), 1)


func test_boosting_past_outruns_it() -> void:
	var events: Array[Dictionary] = _glide_past(0.0, 380.0, 950.0)
	assert_eq(Kit.hits(events), 0)
	assert_eq(Kit.count(events, Events.HAZARD_BEATEN, &"outran"), 1)
