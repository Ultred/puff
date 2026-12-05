class_name EdgeStreaks
extends Node2D
## Speed lines rushing left in the outer bands at the top and bottom of the screen only, never over the play band.
## Each streak is one of the painted speed streaks (picked at random each time it comes round), scaled whole to its
## length and mirrored by data so its head leads the way it rushes; the speed feel sets how many show, how long and
## how bright (data/speed_feel.json "edge_streaks"). A streak fades out toward the inner edge of its band.

var _look: Dictionary
var _rng := RandomNumberGenerator.new()
var _streaks: Array[Dictionary] = []
var _field := Vector2.ZERO
var _pieces: Array[Texture2D] = []


func setup(data: TuningData, field: Vector2) -> void:
	_look = data.table("speed_feel.edge_streaks")
	_field = field
	_rng.seed = int(_look["seed"])
	for art: String in _look["pieces"]:
		_pieces.append(ArtSprite.texture_of(art))
	var tint: Array = _look["tint"]
	for i: int in int(_look["count"]):
		var sprite := Sprite2D.new()
		sprite.flip_h = bool(_look["flip"])
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sprite.modulate = Color(float(tint[0]), float(tint[1]), float(tint[2]), 0.0)
		sprite.visible = false
		add_child(sprite)
		var streak: Dictionary = {"sprite": sprite, "x": _rng.randf_range(0.0, field.x)}
		_roll(streak)
		_streaks.append(streak)


## The visible field (a wide phone shows more than the design width).
func fit(visible_size: Vector2) -> void:
	_field = visible_size


## feel: the speed feel 0..1.
func show_at(feel: float, delta: float) -> void:
	var count: int = _streaks.size()
	var band: float = float(_look["band"]) * _field.y
	var length: Array = _look["length_px"]
	for i: int in count:
		var streak: Dictionary = _streaks[i]
		var sprite: Sprite2D = streak["sprite"]
		# Streak i joins in as the feel passes i / count, so they build up rather than switch on together.
		var amount: float = clampf(feel * float(count) - float(i), 0.0, 1.0)
		sprite.visible = amount > 0.0
		if not sprite.visible:
			continue
		var run_px: float = float(streak["speed"]) * (0.5 + 0.5 * feel) * delta
		var reach: float = lerpf(float(length[0]), float(length[1]), feel) * float(streak["scale"])
		streak["x"] = float(streak["x"]) - run_px
		if float(streak["x"]) < -reach:
			_roll(streak)
			streak["x"] = _field.x + reach * _rng.randf_range(0.0, 1.0)
		var depth: float = float(streak["depth"])
		var size: float = reach / float(sprite.texture.get_width())
		sprite.scale = Vector2(size, size * float(_look["thin"]))
		var edge: float = depth * band
		var x: float = float(streak["x"]) + reach * 0.5
		sprite.position = Vector2(x, edge if streak["top"] else _field.y - edge)
		# Fades in as it enters on the right and out before it leaves on the left, so none pops on or off.
		var fade: float = float(_look["edge_fade_px"])
		var ends: float = smoothstep(0.0, fade, x) * smoothstep(0.0, fade, _field.x - x)
		sprite.modulate.a = float(_look["alpha"]) * amount * ends * (1.0 - smoothstep(0.55, 1.0, depth))


# A new streak: which painted streak, which band, how deep into it (0 = at the screen edge, 1 = at the play band),
# speed and length.
func _roll(streak: Dictionary) -> void:
	var speed: Array = _look["speed_px_s"]
	(streak["sprite"] as Sprite2D).texture = _pieces[_rng.randi_range(0, _pieces.size() - 1)]
	streak["top"] = _rng.randf() < float(_look["top_share"])
	streak["depth"] = _rng.randf()
	streak["speed"] = _rng.randf_range(float(speed[0]), float(speed[1]))
	streak["scale"] = _rng.randf_range(0.6, 1.0)
