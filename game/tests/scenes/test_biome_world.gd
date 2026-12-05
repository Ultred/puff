extends GutTest
## The painted world follows the biome journey: the bay's layers at the start, the reef's past the fade, and back to
## the bay when a new run starts at 0.

const TuningScript := preload("res://autoload/tuning.gd")

var _stack: DepthStack
var _biomes: Biomes
var _on: Dictionary = {}


func before_each() -> void:
	var tuning: TuningData = TuningScript.load_all()
	var depth: Dictionary = tuning.table("depth")
	_biomes = Biomes.new(tuning)
	for effect: Dictionary in depth["effects"]:
		_on[String(effect["id"])] = true
	var specs: Array = depth["layers"].filter(func(s: Dictionary) -> bool: return _biomes.varies(String(s["id"])))
	_stack = DepthStack.new()
	add_child_autofree(_stack)
	_stack.build(specs, depth, [], _biomes)


## The shown copies of the biome-varying layers, as "<biome>/<layer>".
func _shown(distance: float) -> Array[String]:
	_stack.show_at(distance, 0.0, 263.0, 0.0, _on)
	var out: Array[String] = []
	var i: int = 0
	for layer: DepthLayer in _stack.layers:
		var biome: String = String(_biomes.list[i % _biomes.list.size()]["id"])
		var props_shown: bool = layer.get_children().any(func(n: Node) -> bool: return n is Sprite2D and n.visible)
		if layer.visible and (layer.spec["kind"] != "props" or props_shown):
			out.append("%s/%s" % [biome, layer.spec["id"]])
		i += 1
	return out


func _end_px() -> float:
	var reef: Dictionary = _biomes.list[1]
	return (float(reef["from_m"]) + float(reef["fade_m"])) * TuningScript.load_all().num("score.px_per_metre")


func test_each_biome_builds_its_own_copy_up_front() -> void:
	assert_eq(_stack.layers.size(), 3 * _biomes.list.size())


func test_the_bay_shows_at_the_start_and_the_reef_past_the_fade() -> void:
	var bay: Array[String] = _shown(0.0)
	assert_has(bay, "bay/far")
	assert_does_not_have(bay, "reef/far")
	assert_does_not_have(bay, "reef/mid")
	var reef: Array[String] = _shown(_end_px() + 2000.0)
	assert_has(reef, "reef/far")
	assert_does_not_have(reef, "bay/far")
	assert_does_not_have(reef, "bay/mid")


func test_a_new_run_is_back_in_the_bay() -> void:
	_shown(_end_px() * 3.0)
	var again: Array[String] = _shown(0.0)
	assert_has(again, "bay/far")
	assert_does_not_have(again, "reef/far")
