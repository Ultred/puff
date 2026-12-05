class_name DepthStack
extends Node2D
## A run of depth layers (data/depth.json "layers" behind the play layer, "front" in front of it), each wrapped in
## a Node2D so the back layers can zoom 1-3% around Puff's point as speed rises while their Parallax2D scrolls.
## Toggles are by effect id: a layer whose "effect" is off hides; "speeds", "haze" and "drift" change every layer.
## A layer some biome overrides (data/biomes.json) is built once per biome, all up front, and cross-faded by distance.

var layers: Array[DepthLayer] = []

var _wraps: Array[Node2D] = []
## Per layer, the biome whose copy it is (-1 = the same in every biome).
var _biome_of: Array[int] = []
var _biomes: Biomes
var _camera: Dictionary


## Layers whose effect is in skip are not built at all.
func build(specs: Array, depth: Dictionary, skip: Array = [], biomes: Biomes = null) -> void:
	_camera = depth["camera"]
	_biomes = biomes
	for layer_spec: Dictionary in specs:
		if skip.has(layer_spec["effect"]):
			continue
		if biomes != null and biomes.varies(layer_spec):
			for b: int in biomes.list.size():
				_add(biomes.layer_spec(b, layer_spec), depth, b)
		else:
			_add(layer_spec, depth, -1)


func _add(layer_spec: Dictionary, depth: Dictionary, biome: int) -> void:
	var wrap := Node2D.new()
	var layer := DepthLayer.new()
	wrap.add_child(layer)
	add_child(wrap)
	layer.setup(layer_spec, depth["haze"])
	layers.append(layer)
	_wraps.append(wrap)
	_biome_of.append(biome)


func set_floor(seabed: Seabed) -> void:
	for layer: DepthLayer in layers:
		layer.set_floor(seabed)


## speed_share: 0 at run speed, 1 at full boost. puff_y is the centre of Puff on the field. feel: the speed feel 0..1;
## a layer with a "speed_feel" {stretch, smear_px} stretches along x and smears with it, never the play layer.
func show_at(distance: float, speed_share: float, puff_y: float, t: float, on: Dictionary, feel: float = 0.0) -> void:
	var rise: float = puff_y - float(_camera["drift_ref_y"]) if on["drift"] else 0.0
	var zoom: float = 1.0 + float(_camera["zoom_max"]) * clampf(speed_share, 0.0, 1.0) if on["drift"] else 1.0
	var pivot := Vector2(float(_camera["pivot"][0]), float(_camera["pivot"][1]))
	for i: int in layers.size():
		var layer: DepthLayer = layers[i]
		var shown: bool = (layer.effect == "" or bool(on[layer.effect])) and _blend(i, distance)
		layer.visible = shown
		if not shown:
			continue
		var z: float = zoom if layer.spec["zoom"] else 1.0
		var stretch: float = float(layer.spec.get("speed_feel", {}).get("stretch", 0.0)) * feel
		var scale := Vector2(z * (1.0 + stretch), z)
		_wraps[i].scale = scale
		_wraps[i].position = pivot * (Vector2.ONE - scale)
		layer.set_smear(feel)
		layer.set_haze(on["haze"])
		if _biome_of[i] >= 0 and _per_piece(layer):
			var biome: int = _biome_of[i]
			layer.fade_by(func(x: float) -> float: return _biomes.weight(biome, distance + x))
		layer.show_at(distance, not on["speeds"], rise, t)


## True for layers whose pieces each fade by their own place (props and sand life), not the layer as a whole.
func _per_piece(layer: DepthLayer) -> bool:
	return layer.spec["kind"] == "props" or layer.spec["kind"] == "sand_life"


## Shows a biome's copy of a layer by that biome's part of the look at distance; false when it is out of sight. An
## opaque painting lies over the biomes before it at its fade share; props each take the weight at the run distance
## of their place on screen, so the change sweeps in from the right.
func _blend(i: int, distance: float) -> bool:
	var biome: int = _biome_of[i]
	if biome < 0:
		return true
	var layer: DepthLayer = layers[i]
	if _per_piece(layer):
		return true
	var weight: float = _biomes.weight(biome, distance)
	layer.modulate.a = _biomes.share(biome, distance) if layer.spec["kind"] == "image" else weight
	return weight > 0.0


## Fades the pieces of every layer marked "fade_over_play" that overlap any of targets (Puff's box, warnings).
func fade_over(targets: Array[Rect2], fade: Dictionary, dt: float) -> void:
	for layer: DepthLayer in layers:
		if layer.spec.get("fade_over_play", false):
			layer.fade_over(targets, float(fade["alpha"]), float(fade["per_s"]) * dt)
