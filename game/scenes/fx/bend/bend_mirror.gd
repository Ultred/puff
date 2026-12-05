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
	p += p * float(now[&"cheek_swell"]) * w.b * free * (1.0 - maxf(w.g, w.r))
	var tail_x: float = (fixed[&"tail_root"] as Vector2).x
	var wave: float = lerpf(lerpf(_wave_at(rest.x, fixed, now), _wave_at(roots[near].x, fixed, now), w.g),
		_wave_at(tail_x, fixed, now), w.r)
	p.y += wave * free
	return p * (now[&"body_scale"] as Vector2)


static func _wave_at(x: float, fixed: Dictionary, now: Dictionary) -> float:
	var span: float = float(fixed[&"wave_tail_x"]) - float(fixed[&"wave_head_x"])
	var back: float = smoothstep(0.0, 1.0, clampf((x - float(fixed[&"wave_head_x"])) / span, 0.0, 1.0))
	return float(now[&"wave_amp"]) * back * sin(x / float(fixed[&"wave_len"]) * TAU - float(now[&"wave_phase"]))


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
