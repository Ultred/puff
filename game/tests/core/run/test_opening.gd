extends GutTest
## Every run opens with the scripted tutorial in order, with each item's own pickup shape, and only then goes random.

const Kit := preload("res://tests/core/hazards/hazard_kit.gd")


func _generate(seed_value: int, to_distance: float) -> Array:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff()
	var generator := Generator.new(Kit.tuning(), Kit.rng(seed_value))
	var requests: Array[Dictionary] = []
	while puff.distance < to_distance:
		puff.distance += 200.0
		requests.append_array(generator.advance(puff, field))
	return [generator, requests]


func test_the_opening_plays_the_script_in_order_for_any_seed() -> void:
	var script: Array = Kit.tuning().list("opening.script")
	for seed_value: int in [1, 2, 3]:
		var generator: Generator = _generate(seed_value, 30000.0)[0]
		assert_gt(generator.history.size(), script.size())
		for i: int in script.size():
			assert_eq(generator.history[i], StringName(script[i]["pattern"]), "item %d" % i)


func test_the_opening_bubbles_and_pearls_use_its_shapes() -> void:
	var requests: Array[Dictionary] = _generate(1, 3000.0)[1]
	var first_bubbles: Dictionary = requests[0]
	var first_pearls: Dictionary = requests[1]
	assert_eq(first_bubbles["kind"], "bubble")
	assert_eq(first_bubbles["formation"], "line")
	assert_eq(first_bubbles["x"], Kit.num("generator.first_x"))
	var first_y: float = Kit.tuning().table("generator.patterns.bubbles")["place"][0]["args"]["y"]["early"]
	assert_eq(first_bubbles["y"], first_y)
	var middle: float = (Kit.num("field.surface_y") + Kit.num("field.floor_y")) * 0.5
	assert_almost_eq(first_bubbles["y"], middle, 20.0, "the first set waits at mid-height")
	assert_eq(first_pearls["kind"], "pearl")
	assert_eq(first_pearls["formation"], "line")
