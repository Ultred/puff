class_name SeabedLife
extends Node2D
## Small life on the sand (data/depth.json "sand_life"): clusters of the painted reef pieces seated on the Seabed with
## quiet sand between them, a soft shadow under each, kelp and sea fans swaying and a few tiny bubbles rising now and
## then. The world is cut into cells; each cell's pieces come from a generator seeded by the data seed and the cell
## number, so a run repeats but no two stretches look alike. One instance draws one side of the sand ("behind": half
## sunk, a layer before the sand band; "front": seated on it, with shadows); the two layers read the same cells.

## Optional weight_at(screen x) -> 0..1 for each piece (a biome's share of the look there); unset = all shown.
var weight_at: Callable
var _cfg: Dictionary
var _front: bool
var _seabed: Seabed
var _cells: Dictionary = {}
var _shadows := ContactShadows.new()


func setup(spec: Dictionary) -> void:
	_cfg = spec.get("life", Tuning.data.table("depth")["sand_life"])
	_front = String(spec["side"]) == "front"
	if _front:
		_shadows.setup(_cfg["shadow"])
		add_child(_shadows)


## distance: the run's distance; t: seconds, for the sway and the bubbles.
func show_life(seabed: Seabed, distance: float, t: float) -> void:
	_seabed = seabed
	position.x = -distance
	var cell: float = float(_cfg["cell_px"])
	var reach: float = float(_cfg["reach_px"])
	var first: int = floori((distance - reach) / cell)
	var last: int = floori((distance + get_viewport_rect().size.x + reach) / cell)
	for k: int in _cells.keys():
		if k < first or k > last:
			for node: Node in _cells[k]:
				node.queue_free()
			_cells.erase(k)
	var casters: Array[Vector3] = []
	var drops: Array[float] = []
	for k: int in range(first, last + 1):
		if not _cells.has(k):
			_cells[k] = _build(k)
		for node: Node in _cells[k]:
			_move(node, t)
			var weight: float = float(weight_at.call(node.position.x - distance)) if weight_at.is_valid() else 1.0
			(node as Sprite2D).self_modulate.a = weight
			if not node.has_meta(&"bubble"):
				(node as Sprite2D).visible = weight > 0.0
			if _front and node is Sprite2D and not node.has_meta(&"bubble") and weight > 0.0:
				casters.append(Vector3(node.position.x - distance, node.position.y, float(node.get_meta(&"width"))))
				drops.append(float(node.get_meta(&"drop")))
	if _front:
		_shadows.show_under(casters, func(x: float) -> float: return _seabed.at(distance + x), drops)


## The sprites of one cell on this side, each carrying its animation as meta.
func _build(k: int) -> Array[Node]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(_cfg["seed"]), k])
	var out: Array[Node] = []
	var cell: float = float(_cfg["cell_px"])
	var counts: Array = _cfg["cluster_weights"]
	var clusters: int = _pick(rng, counts)
	for c: int in clusters:
		var centre: float = (float(k) + (float(c) + rng.randf_range(0.25, 0.75)) / float(clusters)) * cell
		var pieces: Array = _cfg["pieces"]
		var weights: Array = pieces.map(func(p: Dictionary) -> float: return float(p["weight"]))
		var spread: float = rng.randf_range(float(_cfg["spread_px"][0]), float(_cfg["spread_px"][1]))
		for i: int in rng.randi_range(int(_cfg["cluster_size"][0]), int(_cfg["cluster_size"][1])):
			var piece: Dictionary = pieces[_pick(rng, weights)]
			var behind: bool = rng.randf() < float(_cfg["behind_share"])
			var at: float = centre + rng.randf_range(-spread, spread)
			var node: Sprite2D = _piece(rng, piece, at)
			var bubble: Sprite2D = _bubble(rng, node) if rng.randf() < float(piece["bubbly"]) else null
			# Both sides roll every piece, so they agree on which pieces exist; each keeps its own.
			if behind == _front:
				node.free()
				if bubble != null:
					bubble.free()
				continue
			out.append(node)
			add_child(node)
			if bubble != null:
				out.append(bubble)
				add_child(bubble)
	return out


## One piece at world x: behind the sand's edge it sinks into it (sink_px); in front it sits lane_px down the sand,
## grown a little the nearer it is. Both rolls are always drawn, so the two sides build the same cell.
func _piece(rng: RandomNumberGenerator, piece: Dictionary, at: float) -> Sprite2D:
	var width: float = rng.randf_range(float(piece["width_px"][0]), float(piece["width_px"][1]))
	var sink: float = rng.randf_range(float(piece["sink_px"][0]), float(piece["sink_px"][1]))
	var lane: float = rng.randf_range(float(_cfg["lane_px"][0]), float(_cfg["lane_px"][1]))
	var drop: float = lane if _front else sink
	if _front:
		width *= 1.0 + lane * float(_cfg["lane_grow"])
	var s: ArtSprite = ArtSprite.make({"art": piece["art"], "size_px": [width, 0]})
	var size: Vector2 = s.texture.get_size()
	s.offset = Vector2(-size.x * 0.5, -size.y)
	s.flip_h = rng.randf() < float(_cfg["flip"])
	var shade: float = rng.randf_range(float(_cfg["shade"][0]), float(_cfg["shade"][1]))
	s.modulate = Color(shade * float(_cfg["tint"][0]), shade * float(_cfg["tint"][1]), shade * float(_cfg["tint"][2]))
	s.use_parent_material = true
	s.position = Vector2(at, 0.0)
	s.set_meta(&"width", width)
	s.set_meta(&"drop", drop)
	var period: float = rng.randf_range(float(piece["sway_s"][0]), float(piece["sway_s"][1]))
	DepthFx.set_sway(s, float(piece["sway_deg"]), period, rng)
	s.set_meta(&"height", s.shown.y)
	return s


func _bubble(rng: RandomNumberGenerator, host: Sprite2D) -> Sprite2D:
	var cfg: Dictionary = _cfg["bubbles"]
	var width: float = rng.randf_range(float(cfg["size_px"][0]), float(cfg["size_px"][1]))
	var s: ArtSprite = ArtSprite.make({"art": cfg["art"], "size_px": [width, 0]})
	s.use_parent_material = true
	s.position.x = host.position.x
	s.set_meta(&"bubble", host)
	s.set_meta(&"period", rng.randf_range(float(cfg["period_s"][0]), float(cfg["period_s"][1])))
	s.set_meta(&"phase", rng.randf())
	return s


func _move(node: Node, t: float) -> void:
	var s := node as Sprite2D
	if node.has_meta(&"bubble"):
		_move_bubble(s, t)
		return
	var ground: float = _seabed.at(s.position.x)
	s.position.y = ground + float(s.get_meta(&"drop"))
	DepthFx.sway_prop(s, t)


## A bubble climbs from its host's top for the active share of its period and is gone for the rest.
func _move_bubble(s: Sprite2D, t: float) -> void:
	var cfg: Dictionary = _cfg["bubbles"]
	var host := s.get_meta(&"bubble") as Sprite2D
	var cycle: float = fposmod(t / float(s.get_meta(&"period")) + float(s.get_meta(&"phase")), 1.0)
	var u: float = cycle / float(cfg["active_share"])
	s.visible = u < 1.0
	if not s.visible:
		return
	var top: float = host.position.y - float(host.get_meta(&"height")) * float(cfg["start_share"])
	s.position = Vector2(
		host.position.x + sin(u * TAU * 1.5 + float(s.get_meta(&"phase")) * TAU) * float(cfg["sway_px"]),
		top - u * float(cfg["rise_px"])
	)
	s.modulate.a = sin(PI * u) * float(cfg["alpha"])


## The index a roll lands on in a list of weights.
static func _pick(rng: RandomNumberGenerator, weights: Array) -> int:
	return Rng.weighted(rng, PackedFloat64Array(weights), weights.size() - 1)
