class_name DepthFx
extends RefCounted
## The depth layers' effects from data/depth.json: particles from cut art, and soft additive gradients standing in for
## the light shafts and caustics until their painted renders on black arrive (CLAUDE.md: code never draws the art,
## so these blobs are placeholders, not the look). sway() and pulse() move them.

const DOT_PX := 64


## A soft round gradient, color at the centre fading to clear at the rim.
static func soft_dot(color: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, color)
	g.set_color(1, Color(color, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = DOT_PX
	t.height = DOT_PX
	return t


static func particles(layer: Node2D, spec: Dictionary) -> float:
	var period: float = float(spec["period"])
	var ys: Array = spec["y"]
	var sizes: Array = spec["size_px"]
	var rise: Array = spec["rise"]
	var p := CPUParticles2D.new()
	p.texture = ArtSprite.texture_of(String(spec["image"]))
	var tex_w: float = float(p.texture.get_width())
	p.amount = int(spec["amount"])
	p.lifetime = float(spec["life_s"])
	p.preprocess = p.lifetime
	p.local_coords = true
	p.set(&"use_fixed_seed", true)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.position = Vector2(period * 0.5, (float(ys[0]) + float(ys[1])) * 0.5)
	p.emission_rect_extents = Vector2(period * 0.5, (float(ys[1]) - float(ys[0])) * 0.5)
	p.direction = Vector2.UP
	p.spread = 25.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = float(rise[0])
	p.initial_velocity_max = float(rise[1])
	p.scale_amount_min = float(sizes[0]) / tex_w
	p.scale_amount_max = float(sizes[1]) / tex_w
	var ramp := Gradient.new()
	var a: float = float(spec["alpha"])
	ramp.set_color(0, Color(1, 1, 1, 0))
	ramp.set_color(1, Color(1, 1, 1, 0))
	ramp.add_point(0.15, Color(1, 1, 1, a))
	ramp.add_point(0.85, Color(1, 1, 1, a))
	p.color_ramp = ramp
	p.use_parent_material = true
	layer.add_child(p)
	return period


static func shafts(layer: Node2D, spec: Dictionary) -> float:
	var dot: GradientTexture2D = soft_dot(Color(rgb(spec["color"]), 1.0))
	var length: float = float(spec["length"])
	for x: Variant in spec["x"]:
		var s := Sprite2D.new()
		s.texture = dot
		s.scale = Vector2(float(spec["width"]), length) / float(DOT_PX)
		s.position = Vector2(float(x), float(spec["top_y"]) + length * 0.5)
		s.use_parent_material = true
		layer.add_child(s)
	return float(spec["period"])


static func caustics(layer: Node2D, spec: Dictionary) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec["seed"])
	var dot: GradientTexture2D = soft_dot(Color(rgb(spec["color"]), 1.0))
	var period: float = float(spec["period"])
	var ys: Array = spec["y"]
	var size: Array = spec["size_px"]
	for i: int in int(spec["count"]):
		var s := Sprite2D.new()
		s.texture = dot
		s.scale = Vector2(float(size[0]), float(size[1])) / float(DOT_PX) * rng.randf_range(0.7, 1.3)
		s.position = Vector2(rng.randf_range(0.0, period), rng.randf_range(float(ys[0]), float(ys[1])))
		s.set_meta(&"phase", rng.randf_range(0.0, TAU))
		s.use_parent_material = true
		layer.add_child(s)
	return period


## Sways the shafts about their tops and breathes their alpha. t is seconds.
static func sway(layer: Node2D, spec: Dictionary, t: float) -> void:
	var alpha: Array = spec["alpha"]
	var spans: Array = spec["breathe_s"]
	for i: int in layer.get_child_count():
		var s: Sprite2D = layer.get_child(i)
		var span: float = float(spans[i % spans.size()])
		s.rotation_degrees = float(spec["tilt_deg"]) + float(spec["sway_deg"]) * sin(TAU * t / span + float(i) * 1.7)
		s.modulate.a = lerpf(float(alpha[0]), float(alpha[1]), 0.5 + 0.5 * sin(TAU * t / (span * 1.3) + float(i)))


## Pulses each caustic blob's alpha at its own pace. t is seconds.
static func pulse(layer: Node2D, spec: Dictionary, t: float) -> void:
	var alpha: Array = spec["alpha"]
	var spans: Array = spec["pulse_s"]
	for i: int in layer.get_child_count():
		var s: Sprite2D = layer.get_child(i)
		var phase: float = float(s.get_meta(&"phase"))
		var span: float = lerpf(float(spans[0]), float(spans[1]), 0.5 + 0.5 * sin(phase))
		s.modulate.a = lerpf(float(alpha[0]), float(alpha[1]), 0.5 + 0.5 * sin(TAU * t / span + phase))


## Sways a prop about its foot (the node's origin): meta "sway" (radians), "sway_s" (period) and "phase". A prop with no
## sway stays still. t is seconds.
static func sway_prop(s: Sprite2D, t: float) -> void:
	var swing: float = float(s.get_meta(&"sway", 0.0))
	if swing > 0.0:
		s.skew = swing * sin(TAU * t / float(s.get_meta(&"sway_s")) + float(s.get_meta(&"phase")))


## Marks a prop as swaying: swing in degrees, one sway every period_s, a random phase from rng.
static func set_sway(s: Sprite2D, swing_deg: float, period_s: float, rng: RandomNumberGenerator) -> void:
	s.set_meta(&"sway", deg_to_rad(swing_deg))
	s.set_meta(&"sway_s", period_s)
	s.set_meta(&"phase", rng.randf_range(0.0, TAU))


static func rgb(c: Array) -> Color:
	return Color(float(c[0]), float(c[1]), float(c[2]))
