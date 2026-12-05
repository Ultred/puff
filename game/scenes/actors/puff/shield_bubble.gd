class_name ShieldBubble
extends Node2D
## The Bubble Shield round Puff, drawn with the painted bubble's cut drawings (art/approved/sprites/shield_bubble.png
## and the six-drawing break, shield_break.png). Worn, it is a living soap bubble: a soft body on springs that lags
## behind Puff's travel, stretching along it and wobbling when he turns, bonks or changes size; an uneven breath; its
## sheen turning, drifting and shimmering (shield_sheen.gdshader, never the brown rim); and now and then a little bubble
## forms on the rim and floats away (ShieldDrip). A hit it doesn't take (the warm-up's) only makes it wobble; the hit
## it takes squashes it, then the break plays once (dent, bulge, crack, burst, pieces, last droplets) and fades, and it
## is gone. A shield taken while one is on gives a bright pulse instead of a second bubble. Driven only by the rig's
## step, so a pause or a hit-stop freezes it. Numbers and drawings: data/puff_rig.json "shield".

enum Phase { WORN, HIT, BREAK, GONE }

const SHEEN := preload("res://scenes/actors/puff/shield_sheen.gdshader")

var phase: Phase = Phase.WORN
## The break drawing on show, -1 when none.
var break_at: int = -1
## How many times the break has started since the last reset (a test counts it).
var breaks: int = 0

var _cfg: Dictionary
## Holds the drawings; its transform is the soft body's stretch and lag.
var _body := Node2D.new()
var _drip := ShieldDrip.new()
var _sheen := ShaderMaterial.new()
var _lag_x: Spring
var _lag_y: Spring
var _size: Spring
var _sized: bool = false
var _worn: ArtSprite
var _hit: ArtSprite
var _break: FrameAnim
var _looks: Dictionary = {}
var _squash: Spring
var _t: float = 0.0
var _phase_t: float = 0.0
var _wobble_left: float = 0.0
var _glow: float = 0.0
var _fade_t: float = 0.0


## `data` is the game's tuning (the drip's look comes from data/views.json).
func setup(cfg: Dictionary, data: TuningData) -> void:
	_cfg = cfg
	_squash = Spring.new(cfg["squash"], 1.0)
	var soft: Dictionary = cfg["soft"]
	_lag_x = Spring.new(soft["spring"], 0.0)
	_lag_y = Spring.new(soft["spring"], 0.0)
	_size = Spring.new(cfg["size_spring"], 0.0)
	add_child(_body)
	_sheen.shader = SHEEN
	var sheen: Dictionary = cfg["sheen"]
	for key: String in sheen:
		_sheen.set_shader_parameter(key, float(sheen[key]))
	_worn = _piece(cfg["worn"])
	_hit = _piece(cfg["hit"])
	_worn.material = _sheen
	_hit.material = _sheen
	_break = FrameAnim.of(cfg["break"], Vector2(1.0, 0.0))
	_break.visible = false
	_body.add_child(_break)
	_looks[_break] = cfg["break"]
	add_child(_drip)
	_drip.setup(cfg["drip"], data.table(String(cfg["drip"]["look"])))
	reset()


## No bubble and nothing half-played (a new run).
func reset() -> void:
	phase = Phase.WORN
	break_at = -1
	breaks = 0
	_t = 0.0
	_phase_t = 0.0
	_wobble_left = 0.0
	_glow = 0.0
	_fade_t = 0.0
	_squash.settle(1.0)
	_lag_x.settle(0.0)
	_lag_y.settle(0.0)
	_sized = false
	_body.transform = Transform2D.IDENTITY
	_drip.reset()
	for sprite: ArtSprite in _all():
		sprite.visible = false


## The bubble's drawings (worn, hit, break), for tests and probes; the drip is separate.
func sprites() -> Array[ArtSprite]:
	return _all()


## The little bubble that forms on the rim and floats away.
func drip() -> ShieldDrip:
	return _drip


## A model event: data "on" names what it does to the bubble (break, wobble, refresh); others do nothing.
func react(event_name: String) -> void:
	var action: String = String((_cfg["on"] as Dictionary).get(event_name, ""))
	if not action.is_empty():
		call(action)


## The hit the shield takes: a squash on the hit drawing, then the break.
func take_hit() -> void:
	if phase != Phase.WORN:
		return
	phase = Phase.HIT
	_phase_t = 0.0
	_break.show_frame(0)
	breaks += 1
	_squash.kick(float(_cfg["hit_kick"]))


## A hit the shield doesn't take: a short wobble on the hit drawing while it is up.
func wobble() -> void:
	if phase == Phase.WORN and _worn.visible:
		_wobble_left = float(_cfg["wobble_s"])
		_squash.kick(float(_cfg["wobble_kick"]))


## A bump Puff takes (a bonk, a thud, a gulp): the soft body squashes and wobbles back.
func jiggle() -> void:
	if phase == Phase.WORN:
		_squash.kick(float(_cfg["soft"]["jiggle_kick"]))


## A shield taken: a fresh bubble after a break; a bright pulse on one already up.
func refresh() -> void:
	if phase == Phase.GONE:
		phase = Phase.WORN
	elif phase == Phase.WORN and _worn.visible:
		_glow = 1.0
		_squash.kick(float(_cfg["refresh_kick"]))


## `radius` the bubble's middle (Puff's radius plus the gap), `amount` the shield 0..1, `stretch_x` how much wider
## than tall Puff's drawing is (a charge), `travel` Puff's way through the water (x forward speed, y down speed, each
## about -1 .. 1).
func step(radius: float, amount: float, stretch_x: float, travel: Vector2, dt: float) -> void:
	if dt <= 0.0:
		return
	_t += dt
	_sheen.set_shader_parameter(&"clock", _t)
	# The size follows Puff's through an underdamped spring: it lags a puff-up or a deflate, then wobbles.
	if not _sized or amount <= 0.01:
		_size.settle(radius)
		_sized = true
	_size.target = radius
	_size.step(dt)
	_phase_t += dt
	_wobble_left = maxf(0.0, _wobble_left - dt)
	_glow = maxf(0.0, _glow - dt / float(_cfg["refresh_s"]))
	_squash.step(dt)
	if phase == Phase.HIT and _phase_t >= float(_cfg["hit_s"]):
		phase = Phase.BREAK
		_phase_t = 0.0
		_break.play()
	elif phase == Phase.BREAK:
		_break.advance(dt)
	var fade: float = 1.0
	if phase == Phase.BREAK and not _break.is_playing():
		# The last drawing holds while it fades out.
		_fade_t += dt
		fade = 1.0 - _fade_t / float(_cfg["break_fade_s"])
		if fade <= 0.0:
			phase = Phase.GONE
	else:
		_fade_t = 0.0
	var size: float = _size.value * float(_cfg["ring_r"])
	_step_soft(travel, size, dt)
	for sprite: ArtSprite in _all():
		sprite.visible = false
	match phase:
		Phase.WORN:
			_show_worn(size, amount, stretch_x)
		Phase.HIT:
			_show(_hit, size, Vector2(stretch_x, 1.0), 1.0, 0.0)
		Phase.BREAK:
			_show(_break, size, Vector2(stretch_x, 1.0), fade, 0.0)
	break_at = _break.at if phase == Phase.BREAK else -1
	_drip.step(_body.transform.scaled_local(Vector2.ONE * size), size, phase == Phase.WORN and amount > 0.5, dt)


func _show_worn(size: float, amount: float, stretch_x: float) -> void:
	if amount <= 0.01:
		return
	var grow: float = 1.0 + float(_cfg["refresh_grow"]) * _glow
	var look: Vector2 = Vector2(stretch_x, 1.0) * _breath() * grow
	var sprite: ArtSprite = _hit if _wobble_left > 0.0 else _worn
	# The sheen and the little rim bubbles turn slowly, at a speed that wanders, so the highlights slide.
	var spin: Dictionary = _cfg["spin"]
	var turn: float = float(spin["deg_s"]) * _t + float(spin["sway_deg"]) * sin(TAU * float(spin["sway_hz"]) * _t)
	turn = deg_to_rad(turn) if sprite == _worn else 0.0
	_show(sprite, size, look, float(_cfg["alpha"]) * amount, turn)
	var bright: float = 1.0 + float(_cfg["refresh_bright"]) * _glow
	sprite.modulate = Color(bright, bright, bright, sprite.modulate.a)


# Each drawing is fitted so its ring's radius is `size` and its ring's centre sits on Puff ("centre": where the ring's
# centre is from the drawing's pivot, in ring radii), with the squash spring on top (x and y inverse).
func _show(sprite: ArtSprite, size: float, look: Vector2, alpha: float, turn: float) -> void:
	var entry: Dictionary = _looks[sprite]
	var squash: float = _squash.value
	var stretch: Vector2 = look * Vector2(squash, 1.0 / squash)
	var centre: Array = entry.get("centre", [0.0, 0.0])
	sprite.visible = alpha > 0.0
	sprite.pose(stretch * size / float(entry["ring"]), turn, -Vector2(float(centre[0]), float(centre[1])) * stretch * size)
	sprite.modulate = Color(1.0, 1.0, 1.0, alpha)


# A drawing made 1 px wide, so pose() scales it straight to logic px.
func _piece(look: Dictionary) -> ArtSprite:
	var sprite: ArtSprite = ArtSprite.make(look, Vector2(1.0, 0.0))
	sprite.visible = false
	_body.add_child(sprite)
	_looks[sprite] = look
	return sprite


func _all() -> Array[ArtSprite]:
	return [_worn, _hit, _break]


# Two breaths at unrelated rates, x a little out of step with y, so the bubble never pulses like a machine.
func _breath() -> Vector2:
	var out := Vector2.ONE
	var lag: float = float(_cfg["breath_xy_phase"])
	for wave: Dictionary in _cfg["breath"]:
		var at: float = TAU * float(wave["hz"]) * _t
		out += float(wave["amp"]) * Vector2(sin(at), sin(at + lag))
	return out


# The soft body: a spring on Puff's travel. It stretches the bubble along the way he goes and moves it back against it,
# so it trails him; a turn swings the spring through round and out the other way, then it settles.
func _step_soft(travel: Vector2, size: float, dt: float) -> void:
	var soft: Dictionary = _cfg["soft"]
	var gain := Vector2(float(soft["gain"][0]), float(soft["gain"][1]))
	var want: Vector2 = (travel * gain).limit_length(float(soft["max"]))
	_lag_x.target = want.x
	_lag_y.target = want.y
	_lag_x.step(dt)
	_lag_y.step(dt)
	var lag := Vector2(_lag_x.value, _lag_y.value)
	var axis := Transform2D(lag.angle(), Vector2.ZERO)
	var stretch := Transform2D(0.0, Vector2(1.0 + lag.length(), 1.0 / (1.0 + lag.length())), 0.0, Vector2.ZERO)
	var shape: Transform2D = axis * stretch * axis.affine_inverse()
	shape.origin = -lag * float(soft["trail_r"]) * size
	_body.transform = shape
