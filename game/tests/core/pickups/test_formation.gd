extends GutTest
## Bubble sets and pearl trails come in many shapes, picked the same way for a seed, always inside the swim band.

const Kit := preload("res://tests/core/puff/puff_kit.gd")
const EPSILON := 0.001


func _formation(seed_value: int) -> Formation:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return Formation.new(Kit.tuning(), rng)


func _picks(formation: Formation, times: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for i: int in times:
		formation.make(Formation.PICK, i * 1000.0)
		out.append(formation.last())
	return out


func test_the_same_seed_makes_the_same_shapes() -> void:
	var a: Formation = _formation(4)
	var b: Formation = _formation(4)
	for i: int in 30:
		assert_eq(a.make(Formation.PICK, i * 900.0), b.make(Formation.PICK, i * 900.0))
	assert_eq(_picks(_formation(4), 40), _picks(_formation(4), 40))
	assert_ne(_picks(_formation(4), 40), _picks(_formation(5), 40))


func test_every_formation_stays_inside_the_band_wherever_it_is_asked_for() -> void:
	var top: float = Kit.num("formations.band.top_px")
	var bottom: float = Kit.num("formations.band.bottom_px")
	var formation: Formation = _formation(2)
	for id: StringName in formation.ids():
		for hint: float in [NAN, 0.0, 250.0, Kit.num("field.height")]:
			for _i: int in 10:
				var points: Array[Vector2] = formation.make(id, 500.0, hint)
				assert_gt(points.size(), 2, "%s has too few points" % id)
				for p: Vector2 in points:
					assert_between(p.y, top - EPSILON, bottom + EPSILON, "%s left the band" % id)
					assert_gte(p.x, 500.0 - EPSILON, "%s starts before its x" % id)


func test_fifty_picks_show_plenty_of_variety() -> void:
	var seen: Dictionary = {}
	for id: StringName in _picks(_formation(11), 50):
		seen[id] = true
	assert_gte(seen.size(), 8)


func test_a_shape_is_never_picked_twice_in_a_row() -> void:
	var picks: Array[StringName] = _picks(_formation(5), 200)
	for i: int in range(1, picks.size()):
		assert_ne(picks[i], picks[i - 1], "picked %s twice in a row" % picks[i])


func test_a_named_shape_is_centred_on_the_height_asked_for() -> void:
	var points: Array[Vector2] = _formation(1).make(&"line", 300.0, 220.0)
	for p: Vector2 in points:
		assert_eq(p.y, 220.0)
	assert_eq(points[0].x, 300.0)
