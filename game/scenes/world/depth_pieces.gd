class_name DepthPieces
extends RefCounted
## Lays out a depth layer's painted pieces from its data/depth.json entry: one wide image or strip repeated with a
## mirrored copy (so the join matches), or separate props scattered by a seeded layout along the layer's period.
## Each builder adds the sprites to the layer and returns the width after which the layer repeats.


static func wide(layer: Node2D, spec: Dictionary, art: DepthArt) -> float:
	var tex: Texture2D = art.texture(String(spec["image"]))
	var height: float = float(spec["height"])
	var width: float = height * float(tex.get_width()) / float(tex.get_height())
	for i: int in 2:
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		s.flip_h = i == 1
		s.scale = Vector2.ONE * height / float(tex.get_height())
		s.position = Vector2(width * i, float(spec["top_y"]))
		s.use_parent_material = true
		layer.add_child(s)
	return width * 2.0


static func props(layer: Node2D, spec: Dictionary, art: DepthArt) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec["seed"])
	var period: float = float(spec["period"])
	var count: int = int(spec["count"])
	var names: Array = spec["props"]
	var widths: Array = spec["width_px"]
	var bottoms: Array = spec["bottom_y"]
	var start: int = rng.randi_range(0, names.size() - 1)
	for i: int in count:
		var name: String = names[(start + i) % names.size()]
		var s: Sprite2D = art.sprite(name, rng.randf_range(float(widths[0]), float(widths[1])))
		var size: Vector2 = s.texture.get_size()
		s.offset = Vector2(-size.x * 0.5, -size.y)
		s.flip_h = rng.randf() < float(spec["flip"])
		var x: float = (float(i) + rng.randf_range(0.2, 0.8)) * period / float(count)
		s.position = Vector2(x, rng.randf_range(float(bottoms[0]), float(bottoms[1])))
		s.use_parent_material = true
		layer.add_child(s)
	return period


## The screen rectangle a piece covers.
static func screen_rect(s: Sprite2D) -> Rect2:
	var local := Rect2(s.offset, s.texture.get_size())
	return s.get_global_transform() * local
