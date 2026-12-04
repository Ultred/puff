extends GutTest
## Hanging at the surface calls a seabird: its shadow warns 1.25 s the first time and 0.8 s after, then it dives.
## A big Puff is dropped (pushed down), a small one is snatched, and staying deep never calls it.

const Kit := preload("res://tests/core/hazards/hazard_kit.gd")
const SURFACE_Y: float = 90.0


func _bird(field: HazardField) -> Hazard:
	for hazard: Hazard in field.hazards:
		if hazard is Seabird:
			return hazard
	return null


func test_each_shadow_warns_before_the_dive_and_the_first_is_longer() -> void:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff(SURFACE_Y)
	var bird: Hazard = _bird(field)
	var warned_at: Array[float] = []
	var diving_at: Array[float] = []
	var was: Hazard.Phase = bird.phase
	for _i: int in roundi(14.0 / Kit.STEP):
		puff.step(puff.swim.y > SURFACE_Y, true, Kit.STEP)
		field.step(Kit.STEP, puff)
		field.drain_events()
		if bird.phase != was:
			if bird.phase == Hazard.Phase.WARN:
				warned_at.append(puff.time)
			if bird.phase == Hazard.Phase.ACTIVE:
				diving_at.append(puff.time)
			was = bird.phase
	assert_gte(diving_at.size(), 2, "a big Puff that stays at the top calls a second bird")
	assert_almost_eq(diving_at[0] - warned_at[0], Kit.num("hazards.kinds.seabird.first_warn_s"), Kit.STEP * 2.0)
	assert_almost_eq(diving_at[1] - warned_at[1], Kit.num("hazards.kinds.seabird.warn_s"), Kit.STEP * 2.0)


func test_a_big_puff_is_dropped_and_pushed_down() -> void:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff(SURFACE_Y)
	var events: Array[Dictionary] = Kit.play(puff, field, 7.0, SURFACE_Y, Kit.Mode.HOLD)
	assert_eq(Kit.hits(events), 0)
	assert_gte(Kit.count(events, Events.HAZARD_BEATEN, &"dropped"), 1)
	for event: Dictionary in events:
		if event.get(Hazard.KEY_OUTCOME) == &"dropped":
			assert_eq(float(event["push_vy"]), Kit.num("hazards.kinds.seabird.outcomes.dropped.push_vy"))


func test_a_small_puff_at_the_surface_is_snatched() -> void:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff(SURFACE_Y)
	var events: Array[Dictionary] = Kit.play(puff, field, 7.0, SURFACE_Y, Kit.Mode.SMALL)
	assert_gte(Kit.hits(events), 1)


func test_staying_deep_never_calls_it() -> void:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff(300.0)
	var events: Array[Dictionary] = Kit.play(puff, field, 12.0, 300.0, Kit.Mode.SMALL)
	assert_eq(Kit.count(events, Events.HAZARD_WARNED), 0)


func test_it_waits_for_room_under_the_encounter_cap() -> void:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff(SURFACE_Y)
	var bird: Hazard = _bird(field)
	Kit.crowd(field, puff, 700.0)
	Kit.glide(puff, field, 4.0, 100.0)
	assert_eq(bird.phase, Hazard.Phase.WAIT, "Puff sat at the top, but three encounters are already out")
	var events: Array[Dictionary] = Kit.glide(puff, field, 3.0, 300.0)
	assert_eq(Kit.count(events, Events.HAZARD_WARNED), 1, "once they pass, the bird comes")
