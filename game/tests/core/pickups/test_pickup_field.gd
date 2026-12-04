extends GutTest
## The field turns spawn requests into pickups the same way for the same seed, and every data kind has a class.

const Kit := preload("res://tests/core/puff/puff_kit.gd")


func _field(seed_value: int) -> PickupField:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return PickupField.new(Kit.tuning(), rng)


func _positions(field: PickupField) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for pickup: Pickup in field.pickups:
		out.append(pickup.position)
	return out


func _trails(field: PickupField) -> void:
	for i: int in 12:
		field.spawn({"kind": "pearl", "x": 1000.0 + i * 600.0, "formation": "pick"})


func test_every_kind_in_data_has_a_class_and_every_class_has_data() -> void:
	var kinds: Array = Kit.tuning().table("pickups.kinds").keys()
	var classes: Array[StringName] = PickupRegistry.classes().keys()
	assert_eq(kinds.size(), classes.size())
	for kind: String in kinds:
		assert_has(classes, StringName(kind))


func test_a_trail_request_places_a_whole_formation() -> void:
	var field: PickupField = _field(1)
	var added: Array[Pickup] = field.spawn({"kind": "pearl", "x": 900.0, "y": 250.0, "formation": "line"})
	assert_gt(added.size(), 3)
	for pickup: Pickup in added:
		assert_eq(pickup.position.y, 250.0)
		assert_eq(pickup.kind, &"pearl")


func test_a_single_request_places_one_pickup_where_asked() -> void:
	var added: Array[Pickup] = _field(1).spawn({"kind": "shield", "x": 700.0, "y": 200.0})
	assert_eq(added.size(), 1)
	assert_eq(added[0].position, Vector2(700.0, 200.0))


func test_the_same_seed_places_and_pays_the_same() -> void:
	var a: PickupField = _field(9)
	var b: PickupField = _field(9)
	_trails(a)
	_trails(b)
	assert_eq(_positions(a), _positions(b))
	assert_ne(_positions(a), _positions(_with_trails(10)))


func _with_trails(seed_value: int) -> PickupField:
	var field: PickupField = _field(seed_value)
	_trails(field)
	return field


func test_puff_takes_the_pearls_it_swims_through_and_passed_ones_are_dropped() -> void:
	var puff: PuffModel = Kit.model()
	var score := Score.new(Kit.tuning())
	var stats := RunStats.new()
	var field: PickupField = _field(3)
	field.spawn({"kind": "pearl", "x": puff.centre().x, "y": puff.centre().y})
	field.spawn({"kind": "pearl", "x": puff.centre().x, "y": puff.centre().y + 200.0})
	assert_eq(field.step(puff, score, stats).size(), 1)
	puff.distance += Kit.num("field.drop_behind_px") + puff.centre().x + 10.0
	field.step(puff, score, stats)
	assert_eq(field.pickups.size(), 0)
	assert_eq(stats.count(RunStats.PEARLS), 1)


func test_a_linked_loss_takes_only_the_pickups_of_that_pick() -> void:
	var field: PickupField = _field(1)
	var pearl: Pickup = field.spawn({"kind": "clam_pearl", "x": 900.0, "y": 250.0, "link": 7})[0]
	var other: Pickup = field.spawn({"kind": "clam_pearl", "x": 1500.0, "y": 250.0, "link": 8})[0]
	field.lose_linked(7)
	assert_true(pearl.lost)
	assert_false(other.lost)
