extends GutTest
## The biome journey: every run starts in the bay and fades into the reef by distance, look only.

const Kit := preload("res://tests/core/puff/puff_kit.gd")

var _biomes: Biomes
var _px: float
var _reef: Dictionary


func before_each() -> void:
	_biomes = Biomes.new(Kit.tuning())
	_px = Kit.num("score.px_per_metre")
	_reef = _biomes.list[1]


func _m(metres: float) -> float:
	return metres * _px


func test_the_run_starts_in_the_bay_and_stays_there_until_the_fade() -> void:
	var start: float = float(_reef["from_m"])
	for metres: float in [0.0, start * 0.5, start - 1.0]:
		assert_eq(_biomes.at(_m(metres)), "bay")
		assert_eq(_biomes.weight(0, _m(metres)), 1.0)
		assert_eq(_biomes.weight(1, _m(metres)), 0.0)


func test_mid_fade_blends_both_and_the_weights_add_up() -> void:
	var mid: float = float(_reef["from_m"]) + float(_reef["fade_m"]) * 0.5
	var bay: float = _biomes.weight(0, _m(mid))
	var reef: float = _biomes.weight(1, _m(mid))
	assert_almost_eq(bay, 0.5, 0.01)
	assert_almost_eq(bay + reef, 1.0, 0.0001)


func test_the_fade_never_jumps() -> void:
	var from: float = _m(float(_reef["from_m"]))
	var span: float = _m(float(_reef["fade_m"]))
	var last: float = 0.0
	for step: int in range(1, 101):
		var now: float = _biomes.weight(1, from + span * float(step) / 100.0)
		assert_lt(now - last, 0.03, "the reef fades in smoothly")
		assert_true(now >= last)
		last = now


func test_past_the_fade_it_is_all_reef() -> void:
	var end: float = float(_reef["from_m"]) + float(_reef["fade_m"])
	for metres: float in [end, end + 1.0, end * 10.0]:
		assert_eq(_biomes.at(_m(metres)), "reef")
		assert_eq(_biomes.weight(1, _m(metres)), 1.0)
		assert_eq(_biomes.weight(0, _m(metres)), 0.0)


func test_the_reef_is_exactly_the_depth_data() -> void:
	for spec: Dictionary in Kit.tuning().list("depth.layers") + Kit.tuning().list("depth.front"):
		var made: Dictionary = _biomes.layer_spec(1, spec)
		if spec["kind"] == "sand_life":
			assert_eq(made["life"], Kit.tuning().table("depth")["sand_life"])
			made.erase("life")
		assert_eq(made, spec, String(spec["id"]))
