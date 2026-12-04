extends GutTest
## The tiger shark warns 1.2 s from behind, then chases at 1.62x base speed: puffing doesn't scare it, boosting
## gets away, it gives up after 9.5 s, and a Mega Puff bonks it.

const Kit := preload("res://tests/core/hazards/hazard_kit.gd")


func _set_up(at_y: float = 250.0) -> Array:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff(at_y)
	var tiger: Hazard = Kit.place(field, &"tiger", puff, 600.0)
	return [field, puff, tiger]


func test_it_warns_before_it_can_hit() -> void:
	var made: Array = _set_up()
	var lead: float = Kit.warning_lead(made[1], made[0], made[2], 3.0, 300.0)
	assert_almost_eq(lead, Kit.num("hazards.kinds.tiger.warn_s"), Kit.STEP * 2.0)


func test_puffing_does_not_scare_it() -> void:
	var made: Array = _set_up()
	var events: Array[Dictionary] = Kit.play(made[1], made[0], 12.0, 250.0, Kit.Mode.HOLD)
	assert_eq(Kit.hits(events), 1)
	assert_eq(Kit.count(events, Hazard.BEATEN), 0)


func test_boosting_gets_away() -> void:
	var made: Array = _set_up()
	var events: Array[Dictionary] = Kit.play(made[1], made[0], 12.0, 250.0, Kit.Mode.RHYTHM)
	assert_eq(Kit.hits(events), 0)
	assert_eq(Kit.count(events, Hazard.BEATEN, &"escape"), 1)


func test_it_gives_up_after_nine_and_a_half_seconds() -> void:
	var made: Array = _set_up()
	var field: HazardField = made[0]
	var puff: PuffModel = made[1]
	var tiger: Hazard = made[2]
	var pace: float = puff.ramp.at(puff.distance) * Kit.num("hazards.kinds.tiger.chase_mul")
	Kit.glide(puff, field, 0.5, pace)
	assert_ne(tiger.phase, Hazard.Phase.WAIT, "the tiger came out")
	var before: Array[Dictionary] = Kit.glide(puff, field, Kit.num("hazards.kinds.tiger.give_up_s") - 0.6, pace)
	assert_eq(Kit.count(before, Hazard.BEATEN, &"escape"), 0, "still chasing just before 9.5 s")
	var after: Array[Dictionary] = Kit.glide(puff, field, 0.3, pace)
	assert_eq(Kit.count(after, Hazard.BEATEN, &"escape"), 1)
	assert_eq(Kit.hits(before) + Kit.hits(after), 0)


func test_mega_bonks_it() -> void:
	var made: Array = _set_up()
	var puff: PuffModel = made[1]
	puff.start_mega()
	var events: Array[Dictionary] = Kit.play(puff, made[0], 6.0, 250.0, Kit.Mode.HOLD)
	assert_eq(Kit.hits(events), 0)
	assert_eq(Kit.count(events, Hazard.BEATEN, &"bonk"), 1)
