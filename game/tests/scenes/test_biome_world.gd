extends GutTest
## The painted world follows the biome journey: the bay's layers at the start, the reef's past the fade, and back to
## the bay when a new run starts at 0.

const TuningScript := preload("res://autoload/tuning.gd")

var _stack: DepthStack
var _biomes: Biomes
var _on: Dictionary = {}
var _depth: Dictionary
var _tuning: TuningData


func before_each() -> void:
	_tuning = TuningScript.load_all()
	_depth = _tuning.table("depth")
	_biomes = Biomes.new(_tuning)
	for effect: Dictionary in _depth["effects"]:
		_on[String(effect["id"])] = true
	var specs: Array = _depth["layers"].filter(_biomes.varies) + _depth["front"].filter(_biomes.varies)
	_stack = DepthStack.new()
	add_child_autofree(_stack)
	_stack.build(specs, _depth, [], _biomes)
	_stack.set_floor(Seabed.new(_tuning))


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
	assert_eq(_stack.layers.size(), 6 * _biomes.list.size())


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


## The folders of the textures of the pieces now shown in the layer with this id (one folder per biome's art).
func _folders(layer_id: String, distance: float) -> Array[String]:
	_stack.show_at(distance, 0.0, 263.0, 0.0, _on)
	var out: Array[String] = []
	for layer: DepthLayer in _stack.layers:
		if layer.spec["id"] != layer_id or not layer.visible:
			continue
		var nodes: Array[Node] = layer.get_children()
		for life: Node in nodes.filter(func(n: Node) -> bool: return n is SeabedLife):
			nodes.append_array(life.get_children())
		for n: Node in nodes:
			var s := n as Sprite2D
			var shown: bool = s != null and s.visible and not s.is_queued_for_deletion() and s.self_modulate.a > 0.0
			if shown and s.texture != null and s.texture.resource_path.contains("/world/"):
				var folder: String = s.texture.resource_path.get_base_dir().get_file()
				if not out.has(folder):
					out.append(folder)
	return out


func test_the_bays_occluders_and_sand_life_are_bay_pieces_and_the_reefs_are_reef_pieces() -> void:
	for id: String in ["occluders", "sand_back", "sand_front"]:
		assert_eq(_folders(id, 0.0), ["bay"] as Array[String], "%s at 0 m" % id)
		var past: Array[String] = _folders(id, _end_px() + 20000.0)
		assert_does_not_have(past, "bay", "%s past the fade" % id)
		assert_has(past, "shallows", "%s past the fade" % id)

