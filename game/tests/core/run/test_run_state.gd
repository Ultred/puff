extends GutTest
## The run's fixed step wires the parts together: only the generator places bubbles, and a clam that shuts on Puff
## takes its pearl with it, even when the warm-up saves him.

const Kit := preload("res://tests/core/hazards/hazard_kit.gd")


func test_every_bubble_set_comes_from_the_generator() -> void:
	var run := RunState.new(Kit.tuning(), 3, true)
	run.step(false, false, Kit.STEP)
	var first_y: float = Kit.tuning().table("generator.patterns.bubbles")["place"][0]["args"]["y"]["early"]
	assert_eq(run.stream.positions[0], Vector2(Kit.num("generator.first_x"), first_y), "the opening's line, once")
	for _i: int in roundi(30.0 / Kit.STEP):
		run.step(run.model.swim.y > 250.0, false, Kit.STEP)
		if run.is_over():
			break
	assert_gt(run.stream.sets_made, 3)
	assert_eq(run.stream.sets_made, run.generator.history.count(&"bubbles"), "one set per bubble pick, no extras")


func test_a_clam_that_shuts_on_a_saved_puff_takes_its_pearl_along() -> void:
	var run := RunState.new(Kit.tuning(), 1, true)
	run.step(false, false, Kit.STEP)
	var clam: Hazard = Kit.place(run.field, &"clam", run.model, 500.0, {"cy": 250.0}, 999)
	var pearl: Pickup = run.pickups.spawn(clam.carried()[0])[0]
	var hits: int = 0
	for _i: int in roundi(8.0 / Kit.STEP):
		run.step(run.model.swim.y > 250.0, true, Kit.STEP)
		for event: Dictionary in run.drain_events():
			if event[Events.KEY_NAME] == Events.HAZARD_HIT and event[Hazard.KEY_LINK] == clam.group:
				hits += 1
	assert_eq(hits, 1, "a big Puff can't fit through the shut clam")
	assert_false(run.is_over(), "the warm-up saved him")
	assert_gt(run.model.centre().x, pearl.position.x + Kit.num("hazards.kinds.clam.pass_px"), "he swam past it")
	assert_true(pearl.lost)
	assert_false(pearl.taken, "a lost pearl is never taken")
