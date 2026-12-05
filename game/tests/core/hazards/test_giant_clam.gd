extends GutTest
## The clam starts closing well before Puff reaches it; a small Puff aimed at the middle slips through, a big one is
## caught (its pearl is lost), boosting beats the shut, Mega smashes it, and early clams stop at a wider gap.

const Kit := preload("res://tests/core/hazards/hazard_kit.gd")
const MIDDLE: float = 280.0


func _clam_run(amount: float, at_y: float, min_gap: float, speed: float = 345.0) -> Array[Dictionary]:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff(at_y)
	Kit.set_size(puff, amount)
	Kit.place(field, &"clam", puff, 1100.0, {"cy": MIDDLE, "min_gap": min_gap})
	return Kit.glide(puff, field, 5.0, speed)


func test_it_warns_before_it_can_hit() -> void:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff(MIDDLE)
	var clam: Hazard = Kit.place(field, &"clam", puff, 1100.0, {"cy": MIDDLE})
	assert_gt(Kit.warning_lead(puff, field, clam, 5.0, 900.0), 0.4, "it creaks shut in sight, even at a fast boost")


func test_a_small_puff_aimed_at_the_pearl_slips_through() -> void:
	var events: Array[Dictionary] = _clam_run(0.0, MIDDLE, 56.0)
	assert_eq(Kit.hits(events), 0)
	assert_eq(Kit.count(events, Events.HAZARD_BEATEN, &"through"), 1)


func test_a_big_puff_is_caught_and_the_pearl_is_lost() -> void:
	var events: Array[Dictionary] = _clam_run(1.0, MIDDLE, 56.0)
	assert_eq(Kit.hits(events), 1)
	for event: Dictionary in events:
		if event[Events.KEY_NAME] == Events.HAZARD_HIT:
			assert_true(event["lose_linked"])
			assert_true(event[&"too_big"])


func test_boosting_through_beats_the_shut() -> void:
	assert_eq(Kit.hits(_clam_run(0.6, MIDDLE, 56.0)), 1, "a slow half-puffed Puff arrives after it shut")
	assert_eq(Kit.hits(_clam_run(0.6, MIDDLE, 56.0, 900.0)), 0, "the same Puff boosting arrives while it's open")


func test_mega_smashes_it() -> void:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff(150.0)
	puff.start_mega()
	Kit.place(field, &"clam", puff, 1100.0, {"cy": MIDDLE})
	var events: Array[Dictionary] = Kit.glide(puff, field, 5.0, 600.0)
	assert_eq(Kit.hits(events), 0)
	assert_eq(Kit.count(events, Events.HAZARD_BEATEN, &"smash"), 1)


func test_an_early_clam_leaves_more_room_than_a_later_one() -> void:
	var gaps: Dictionary = Kit.tuning().table("generator.patterns")["clam"]["place"][0]["args"]["min_gap"]
	assert_eq(Kit.hits(_clam_run(0.45, MIDDLE, float(gaps["early"]))), 0, "a medium Puff fits the early gap")
	assert_eq(Kit.hits(_clam_run(0.45, MIDDLE, float(gaps["then"]))), 1, "but not the later one")


func test_it_carries_its_pearl_linked_to_it() -> void:
	var field: HazardField = Kit.field()
	var clam: Hazard = Kit.place(field, &"clam", Kit.puff(), 1100.0, {"cy": MIDDLE}, 14)
	var carried: Array[Dictionary] = clam.carried()
	assert_eq(carried.size(), 1)
	assert_eq(carried[0]["kind"], "clam_pearl")
	assert_eq(carried[0]["link"], 14)
	assert_eq(carried[0]["y"], MIDDLE)


# A shielded Puff the clam shuts on loses the shield once and swims on; one contact is one hit.
func test_a_shield_is_broken_once_by_one_shut() -> void:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff(MIDDLE)
	Kit.set_size(puff, 1.0)
	puff.has_shield = true
	Kit.place(field, &"clam", puff, 1100.0, {"cy": MIDDLE, "min_gap": 56.0})
	var events: Array[Dictionary] = Kit.glide(puff, field, 5.0, 345.0)
	assert_eq(Kit.hits(events), 1)
	for _i: int in Kit.hits(events):
		puff.hit()
	assert_false(puff.is_over, "the shield should have saved Puff")
	assert_false(puff.has_shield)
