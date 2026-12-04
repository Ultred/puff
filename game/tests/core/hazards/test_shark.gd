extends GutTest
## The shark shows its "!" well before it can reach Puff; a big Puff bonks it,
## a small one is gulped, swimming clear avoids it.

const Kit := preload("res://tests/core/hazards/hazard_kit.gd")


func _meet(target_y: float, mode: Kit.Mode) -> Array[Dictionary]:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff(target_y)
	Kit.place(field, &"shark", puff, 1100.0, {"y": 250.0})
	return Kit.play(puff, field, 6.0, target_y, mode)


func test_it_warns_before_it_can_hit() -> void:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff(450.0)
	var shark: Hazard = Kit.place(field, &"shark", puff, 1100.0, {"y": 250.0})
	var lead: float = Kit.warning_lead(puff, field, shark, 5.0, 900.0)
	assert_gt(lead, 0.5, "the edge marker shows for a while even at a fast boost")


func test_a_big_puff_bonks_it() -> void:
	var events: Array[Dictionary] = _meet(250.0, Kit.Mode.HOLD)
	assert_eq(Kit.hits(events), 0)
	assert_eq(Kit.count(events, Hazard.BEATEN, &"bonk"), 1)


func test_a_small_puff_is_gulped() -> void:
	var events: Array[Dictionary] = _meet(250.0, Kit.Mode.SMALL)
	assert_eq(Kit.hits(events), 1)


func test_swimming_clear_of_it_is_safe() -> void:
	var events: Array[Dictionary] = _meet(180.0, Kit.Mode.SMALL)
	assert_eq(Kit.hits(events), 0)
