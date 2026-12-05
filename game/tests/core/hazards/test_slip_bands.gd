extends GutTest
## Nets and jellyfish come into view before Puff reaches them; a small Puff slips through, a bigger one is caught or
## stung, dodging around a part net or a jellyfish avoids it, and Mega smashes both.

const Kit := preload("res://tests/core/hazards/hazard_kit.gd")


func _cross(kind: StringName, args: Dictionary, amount: float, at_y: float, mega: bool = false) -> Array[Dictionary]:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff(at_y)
	Kit.set_size(puff, amount)
	if mega:
		puff.start_mega()
	Kit.place(field, kind, puff, 1000.0, args)
	return Kit.glide(puff, field, 4.0, 400.0)


func test_both_warn_before_they_can_hit() -> void:
	for kind: StringName in [&"net", &"jelly"]:
		var field: HazardField = Kit.field()
		var puff: PuffModel = Kit.puff()
		var band: Hazard = Kit.place(field, kind, puff, 1000.0, {"variant": "full", "y": 250.0})
		assert_gt(Kit.warning_lead(puff, field, band, 4.0, 900.0), 0.6, "%s is on screen first" % kind)


func test_a_small_puff_slips_through_a_full_net_and_a_big_one_is_caught() -> void:
	var small: Array[Dictionary] = _cross(&"net", {"variant": "full"}, 0.0, 250.0)
	assert_eq(Kit.hits(small), 0)
	assert_eq(Kit.count(small, Events.HAZARD_BEATEN, &"slip"), 1)
	assert_eq(Kit.hits(_cross(&"net", {"variant": "full"}, 0.5, 250.0)), 1)


func test_a_big_puff_dodges_under_a_top_net() -> void:
	assert_eq(Kit.hits(_cross(&"net", {"variant": "top"}, 1.0, 420.0)), 0)
	assert_eq(Kit.hits(_cross(&"net", {"variant": "top"}, 1.0, 200.0)), 1)


func test_a_jellyfish_is_dodged_around_and_stings_a_puffed_puff_in_its_tentacles() -> void:
	assert_eq(Kit.hits(_cross(&"jelly", {"y": 300.0}, 0.6, 160.0)), 0)
	assert_eq(Kit.hits(_cross(&"jelly", {"y": 300.0}, 0.6, 360.0)), 1)


func test_mega_smashes_through() -> void:
	for kind: StringName in [&"net", &"jelly"]:
		var events: Array[Dictionary] = _cross(kind, {"variant": "full", "y": 250.0}, 1.0, 250.0, true)
		assert_eq(Kit.hits(events), 0)
		assert_eq(Kit.count(events, Events.HAZARD_BEATEN, &"smash"), 1)


func test_a_net_right_after_a_mega_can_be_slipped() -> void:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff(250.0)
	puff.start_mega()
	Kit.play(puff, field, 10.0, 250.0, Kit.Mode.SMALL, func() -> bool: return not puff.mega.is_active())
	Kit.place(field, &"net", puff, 150.0, {"variant": "full"})
	var events: Array[Dictionary] = Kit.play(puff, field, 2.0, 250.0, Kit.Mode.SMALL)
	assert_eq(Kit.hits(events), 0, "Puff comes out of Mega small enough to slip through")
	assert_eq(Kit.count(events, Events.HAZARD_BEATEN, &"slip"), 1)
