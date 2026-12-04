class_name BendMirror
extends RefCounted
## bend.gdshader's vertex maths on the CPU, so the pop test can see where a Bend's vertices are drawn and flag a jump
## between two frames. Keep it in step with the shader: same order, same weights (bilinear, texel centres).


## Where every `every`-th rest vertex of `bend` is drawn now, in the Bend's own pixels.
static func points(bend: Bend, every: int) -> PackedVector2Array:
	var now: Dictionary = bend.amounts()
	var fixed: Dictionary = bend.fixed
	var out := PackedVector2Array()
	for i: int in range(0, bend.rest_points.size(), every):
		out.append(_vertex(bend.rest_points[i], _weight(bend.weights, bend.rest_uvs[i]), fixed, now))
	return out


static func _vertex(rest: Vector2, w: Color, fixed: Dictionary, now: Dictionary) -> Vector2:
	var free: float = w.a
	var roots: PackedVector2Array = fixed[&"fin_root"]
	var near: int = 0
	for i: int in roots.size():
		if rest.distance_to(roots[i]) < rest.distance_to(roots[near]):
			near = i
	var p: Vector2 = _turn(rest, roots[near], (now[&"fin_angle"] as PackedFloat32Array)[near] * w.g * free)
	p = _turn(p, fixed[&"tail_root"], float(now[&"tail_angle"]) * w.r * free)
	p += p * float(now[&"cheek_swell"]) * w.b * free
	var span: float = float(fixed[&"wave_tail_x"]) - float(fixed[&"wave_head_x"])
	var back: float = smoothstep(0.0, 1.0, clampf((rest.x - float(fixed[&"wave_head_x"])) / span, 0.0, 1.0))
	var wave: float = sin(rest.x / float(fixed[&"wave_len"]) * TAU - float(now[&"wave_phase"]))
	p.y += float(now[&"wave_amp"]) * back * free * wave
	var eyes: PackedVector2Array = fixed[&"eye_at"]
	for i: int in eyes.size():
		var r: float = (fixed[&"eye_r"] as PackedFloat32Array)[i]
		var near_eye: float = 1.0 - smoothstep(r, r * 1.35, rest.distance_to(eyes[i]))
		p.y = lerpf(p.y, eyes[i].y + (p.y - eyes[i].y) * (1.0 - float(now[&"eye_squash"])), near_eye)
	return p * (now[&"body_scale"] as Vector2)


static func _turn(p: Vector2, centre: Vector2, angle: float) -> Vector2:
	return centre + (p - centre).rotated(angle)


static func _weight(map: Image, uv: Vector2) -> Color:
	var size := Vector2(map.get_size())
	var at: Vector2 = uv * size - Vector2(0.5, 0.5)
	var cell := Vector2i(floori(at.x), floori(at.y))
	var f: Vector2 = at - Vector2(cell)
	var top: Color = _texel(map, cell).lerp(_texel(map, cell + Vector2i(1, 0)), f.x)
	var bottom: Color = _texel(map, cell + Vector2i(0, 1)).lerp(_texel(map, cell + Vector2i(1, 1)), f.x)
	return top.lerp(bottom, f.y)


static func _texel(map: Image, at: Vector2i) -> Color:
	return map.get_pixelv(at.clamp(Vector2i.ZERO, map.get_size() - Vector2i.ONE))
