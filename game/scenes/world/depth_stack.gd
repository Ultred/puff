class_name DepthStack
extends Node2D
## A run of depth layers (data/depth.json "layers" behind the play layer, "front" in front of it), each wrapped in
## a Node2D so the back layers can zoom 1-3% around Puff's point as speed rises while their Parallax2D scrolls.
## Toggles are by effect id: a layer whose "effect" is off hides; "speeds", "haze" and "drift" change every layer.

var layers: Array[DepthLayer] = []

var _wraps: Array[Node2D] = []
var _camera: Dictionary


## Layers whose effect is in skip are not built at all.
func build(specs: Array, depth: Dictionary, skip: Array = []) -> void:
	_camera = depth["camera"]
	for layer_spec: Dictionary in specs:
		if skip.has(layer_spec["effect"]):
			continue
		var wrap := Node2D.new()
		var layer := DepthLayer.new()
		wrap.add_child(layer)
		add_child(wrap)
		layer.setup(layer_spec, depth["haze"])
		layers.append(layer)
		_wraps.append(wrap)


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
		var shown: bool = layer.effect == "" or bool(on[layer.effect])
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
		layer.show_at(distance, not on["speeds"], rise, t)


## Fades the pieces of every layer marked "fade_over_play" that overlap any of targets (Puff's box, warnings).
func fade_over(targets: Array[Rect2], fade: Dictionary, dt: float) -> void:
	for layer: DepthLayer in layers:
		if layer.spec.get("fade_over_play", false):
			layer.fade_over(targets, float(fade["alpha"]), float(fade["per_s"]) * dt)
