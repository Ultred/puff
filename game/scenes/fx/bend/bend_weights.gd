class_name BendWeights
extends RefCounted
## A pose's weight map for bend.gdshader, built from simple masks in data/bend.json plus the pose's own alpha:
## r tail, g fins, b cheek, a free (0 = rigid). A fin's weight is its own painted piece (the fin colour inside its
## zone, grown over its outline, data "weights.fin"), 1 across the whole fin so it turns as one solid piece, easing to
## 0 only over a short band at its hinge so the joint never tears. Rigid = the listed circles (the face: eyes, brows,
## mouth, so no bend ever moves a face part, even a fin that reaches into it) and every painted stroke that is
## not joined to the body (motion lines, marks), found as the alpha's smaller islands. Written to assets by
## tools/bend_weights.gd; the game only loads the PNG.

const POSES_PATH := "res://assets/cast/poses.json"


## The pose's entry in assets/cast/poses.json (texture, pivot, radius, angle), or {} when it is missing. A pose named
## "<anim>_<n>" that poses.json lacks is frame n of the character's cut strip <anim> (FrameAnim), drawn facing right.
static func pose_entry(character: String, pose: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(POSES_PATH))
	var cast: Variant = (parsed as Dictionary).get(character, {}) if parsed is Dictionary else {}
	if cast is Dictionary and (cast as Dictionary).has(pose):
		return cast[pose]
	var split: int = pose.rfind("_")
	var id: String = "%s.%s" % [character, pose.left(split)]
	if split < 0 or not pose.substr(split + 1).is_valid_int() or not FrameAnim.has(id):
		return {}
	var frames: Array = FrameAnim.anim(id)["frames"]
	var n: int = pose.substr(split + 1).to_int()
	return frames[n] if n < frames.size() else {}


## The weight map for one pose: `source` is the pose's RGBA image, `rig` its bend.json pose entry.
static func build(source: Image, rig: Dictionary, cfg: Dictionary) -> Image:
	var scale: float = float(cfg["map_scale"])
	var size := Vector2i(ceili(source.get_width() * scale), ceili(source.get_height() * scale))
	var strokes: PackedByteArray = _loose_strokes(source, float(cfg["alpha_min"]))
	var pad: int = int(cfg["fx_pad_px"])
	var out := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var fins: PackedFloat32Array = _fin_weights(source, rig["fins"], cfg["fin"], size, scale)
	for y: int in size.y:
		for x: int in size.x:
			var at := Vector2((x + 0.5) / scale, (y + 0.5) / scale)
			var fin: float = fins[y * size.x + x]
			var rigid: float = _cover(rig["rigid"], at)
			if _near(strokes, source.get_width(), source.get_height(), Vector2i(at), pad):
				rigid = 1.0
			var tail: float = _cover(rig["tail"]["shapes"], at)
			var cheek: float = _cover(rig["cheek"], at)
			out.set_pixel(x, y, Color(tail, fin, cheek, 1.0 - rigid))
	return out


# Per map pixel, the most of any fin's weight: its piece (fin-coloured paint in its zone, grown by the outline and
# feathered) times a ramp from 0 at its hinge to 1 a "root_band" share of its zone's radius away.
static func _fin_weights(
	source: Image, fins: Array, cfg: Dictionary, size: Vector2i, scale: float
) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(size.x * size.y)
	var edge: float = float(cfg["edge_px"]) * scale
	var feather: float = float(cfg["feather_px"]) * scale
	# Fin paint is looked for this deep in the zone only, so a fin-coloured spike at its rim stays with the body.
	var zone: float = float(cfg["zone_min"])
	for entry: Dictionary in fins:
		var seed := PackedByteArray()
		seed.resize(size.x * size.y)
		for y: int in size.y:
			for x: int in size.x:
				var at := Vector2((x + 0.5) / scale, (y + 0.5) / scale)
				var px := Vector2i(mini(int(at.x), source.get_width() - 1), mini(int(at.y), source.get_height() - 1))
				if _cover(entry["shapes"], at) >= zone and _is_fin(source.get_pixelv(px), cfg["colour"]):
					seed[y * size.x + x] = 1
		var centre := Vector2(float(entry["shapes"][0]["at"][0]), float(entry["shapes"][0]["at"][1])) * scale
		var dist: PackedFloat32Array = _distance(_piece_at(seed, size, Vector2i(centre)), size)
		var root := Vector2(float(entry["root"][0]), float(entry["root"][1]))
		var band: float = float(cfg["root_band"]) * float(entry["shapes"][0]["r"])
		for y: int in size.y:
			for x: int in size.x:
				var i: int = y * size.x + x
				var at := Vector2((x + 0.5) / scale, (y + 0.5) / scale)
				var piece: float = 1.0 - smoothstep(edge, edge + feather, dist[i])
				out[i] = maxf(out[i], piece * smoothstep(0.0, band, at.distance_to(root)))
	return out


# Only the fin-coloured paint joined to the fin's middle (`at`, map px), so orange shading on the body near it, which
# would tear the body's outline if it turned with the fin, is left out.
static func _piece_at(seed: PackedByteArray, size: Vector2i, at: Vector2i) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(seed.size())
	var start: int = -1
	var best: float = INF
	for i: int in seed.size():
		var d: float = Vector2(i % size.x, i / size.x).distance_squared_to(Vector2(at))
		if seed[i] == 1 and d < best:
			best = d
			start = i
	if start < 0:
		return out
	var stack := PackedInt32Array([start])
	out[start] = 1
	while not stack.is_empty():
		var i: int = stack[stack.size() - 1]
		stack.resize(stack.size() - 1)
		for n: int in _neighbours(i, size.x, size.y):
			if seed[n] == 1 and out[n] == 0:
				out[n] = 1
				stack.append(n)
	return out


static func _is_fin(c: Color, colour: Dictionary) -> bool:
	var g: Array = colour["g"]
	var green: bool = c.g > float(g[0]) and c.g < float(g[1])
	return c.a > 0.5 and c.r > float(colour["r_min"]) and green and c.b < float(colour["b_max"])


# Distance in map pixels to the nearest seed pixel (a two-pass chamfer, close enough for a feathered edge).
static func _distance(seed: PackedByteArray, size: Vector2i) -> PackedFloat32Array:
	var d := PackedFloat32Array()
	d.resize(size.x * size.y)
	for i: int in d.size():
		d[i] = 0.0 if seed[i] == 1 else 1.0e6
	for y: int in size.y:
		for x: int in size.x:
			var i: int = y * size.x + x
			if x > 0:
				d[i] = minf(d[i], d[i - 1] + 1.0)
			if y > 0:
				d[i] = minf(d[i], d[i - size.x] + 1.0)
				if x > 0:
					d[i] = minf(d[i], d[i - size.x - 1] + 1.4142)
				if x < size.x - 1:
					d[i] = minf(d[i], d[i - size.x + 1] + 1.4142)
	for y: int in range(size.y - 1, -1, -1):
		for x: int in range(size.x - 1, -1, -1):
			var i: int = y * size.x + x
			if x < size.x - 1:
				d[i] = minf(d[i], d[i + 1] + 1.0)
			if y < size.y - 1:
				d[i] = minf(d[i], d[i + size.x] + 1.0)
				if x < size.x - 1:
					d[i] = minf(d[i], d[i + size.x + 1] + 1.4142)
				if x > 0:
					d[i] = minf(d[i], d[i + size.x - 1] + 1.4142)
	return d


# 1 inside a circle's radius, easing to 0 at radius + soft; the most of any listed circle.
static func _cover(shapes: Array, at: Vector2) -> float:
	var most: float = 0.0
	for shape: Dictionary in shapes:
		var centre := Vector2(float(shape["at"][0]), float(shape["at"][1]))
		var r: float = float(shape["r"])
		most = maxf(most, 1.0 - smoothstep(r, r + float(shape["soft"]), at.distance_to(centre)))
	return most


# Every painted pixel outside the biggest island of alpha (the body, fins and tail): 1 per loose stroke pixel.
static func _loose_strokes(source: Image, alpha_min: float) -> PackedByteArray:
	var w: int = source.get_width()
	var h: int = source.get_height()
	var solid := PackedByteArray()
	solid.resize(w * h)
	for y: int in h:
		for x: int in w:
			solid[y * w + x] = 1 if source.get_pixel(x, y).a >= alpha_min else 0
	var label := PackedInt32Array()
	label.resize(w * h)
	var sizes := PackedInt32Array([0])
	var stack := PackedInt32Array()
	for start: int in w * h:
		if label[start] != 0 or solid[start] == 0:
			continue
		var id: int = sizes.size()
		sizes.append(0)
		label[start] = id
		stack.append(start)
		while not stack.is_empty():
			var i: int = stack[stack.size() - 1]
			stack.resize(stack.size() - 1)
			sizes[id] += 1
			for n: int in _neighbours(i, w, h):
				if label[n] == 0 and solid[n] == 1:
					label[n] = id
					stack.append(n)
	var body: int = 1
	for id: int in sizes.size():
		if sizes[id] > sizes[body]:
			body = id
	var loose := PackedByteArray()
	loose.resize(w * h)
	for i: int in w * h:
		loose[i] = 1 if label[i] != 0 and label[i] != body else 0
	return loose


static func _neighbours(i: int, w: int, h: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var x: int = i % w
	if x > 0:
		out.append(i - 1)
	if x < w - 1:
		out.append(i + 1)
	if i >= w:
		out.append(i - w)
	if i < w * (h - 1):
		out.append(i + w)
	return out


static func _near(mask: PackedByteArray, w: int, h: int, at: Vector2i, pad: int) -> bool:
	for y: int in range(maxi(0, at.y - pad), mini(h, at.y + pad + 1)):
		for x: int in range(maxi(0, at.x - pad), mini(w, at.x + pad + 1)):
			if mask[y * w + x] == 1:
				return true
	return false
