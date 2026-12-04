class_name DepthPieces
extends RefCounted
## Lays out a depth layer's painted pieces from its data/depth.json entry: one wide image or strip repeated with a
## cross-faded join (FadedImage, never mirrored), or separate props scattered by a seeded layout along the layer's
## period.
## Each builder adds the sprites to the layer and returns the width after which the layer repeats.


static func wide(layer: Node2D, spec: Dictionary) -> float:
	var tile := FadedImage.new()
	tile.texture = ArtSprite.texture_of(String(spec["image"]))
	tile.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var height: float = float(spec["height"])
	tile.size = Vector2(height * float(tile.texture.get_width()) / float(tile.texture.get_height()), height)
	tile.fade_px = float(spec["fade_px"])
	tile.position = Vector2(0.0, float(spec["top_y"]))
	tile.use_parent_material = true
	layer.add_child(tile)
	return tile.period()


## Props stand on bottom_y [min, max]; with peek_px [min, max] only that much of each shows above edge_y. "sway"
## {art: {deg, period_s}} sways those pieces.
static func props(layer: Node2D, spec: Dictionary) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec["seed"])
	var period: float = float(spec["period"])
	var count: int = int(spec["count"])
	var names: Array = spec["props"]
	var widths: Array = spec["width_px"]
	var start: int = rng.randi_range(0, names.size() - 1)
	for i: int in count:
		var name: String = names[(start + i) % names.size()]
		var width: float = rng.randf_range(float(widths[0]), float(widths[1]))
		var s: ArtSprite = ArtSprite.make({"art": name, "size_px": [width, 0]})
		var size: Vector2 = s.texture.get_size()
		s.offset = Vector2(-size.x * 0.5, -size.y)
		s.flip_h = rng.randf() < float(spec["flip"])
		var x: float = (float(i) + rng.randf_range(0.2, 0.8)) * period / float(count)
		var y: float
		if spec.has("peek_px"):
			var peek: Array = spec["peek_px"]
			y = float(spec["edge_y"]) + s.shown.y - rng.randf_range(float(peek[0]), float(peek[1]))
		else:
			var bottoms: Array = spec["bottom_y"]
			y = rng.randf_range(float(bottoms[0]), float(bottoms[1]))
		s.position = Vector2(x, y)
		var sways: Dictionary = spec.get("sway", {})
		if sways.has(name):
			var sway: Dictionary = sways[name]
			DepthFx.set_sway(s, float(sway["deg"]), rng.randf_range(float(sway["period_s"][0]), float(sway["period_s"][1])), rng)
		s.use_parent_material = true
		layer.add_child(s)
	return period


## The screen rectangle a piece covers.
static func screen_rect(s: Sprite2D) -> Rect2:
	return s.get_global_transform() * s.get_rect()
