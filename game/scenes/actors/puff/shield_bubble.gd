class_name ShieldBubble
extends Node2D
## The Bubble Shield round Puff, drawn with the painted bubble's cut drawings (art/approved/sprites/shield_bubble.png
## and the six-drawing break, shield_break.png): worn, it fades in and out with the shield, breathing, wobbling and its
## sheen slowly turning; a hit it doesn't take (the warm-up's) only makes it wobble; the hit it takes squashes it, then
## the break plays once (dent, bulge, crack, burst, pieces, last droplets) and fades, and it is gone. A shield taken
## while one is on gives a bright pulse instead of a second bubble. Driven only by the rig's step, so a pause or a
## hit-stop freezes it. Numbers and drawings: data/puff_rig.json "shield".

enum Phase { WORN, HIT, BREAK, GONE }

var phase: Phase = Phase.WORN
## The break drawing on show, -1 when none.
var break_at: int = -1
## How many times the break has started since the last reset (a test counts it).
var breaks: int = 0

var _cfg: Dictionary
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


func setup(cfg: Dictionary) -> void:
	_cfg = cfg
	_squash = Spring.new(cfg["squash"], 1.0)
	_worn = _piece(cfg["worn"])
	_hit = _piece(cfg["hit"])
	_break = FrameAnim.of(cfg["break"], Vector2(1.0, 0.0))
	_break.visible = false
	add_child(_break)
	_looks[_break] = cfg["break"]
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
	for sprite: ArtSprite in _all():
		sprite.visible = false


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


## A shield taken: a fresh bubble after a break; a bright pulse on one already up.
func refresh() -> void:
	if phase == Phase.GONE:
		phase = Phase.WORN
	elif phase == Phase.WORN and _worn.visible:
		_glow = 1.0
		_squash.kick(float(_cfg["refresh_kick"]))


## `radius` the bubble's middle (Puff's radius plus the gap), `amount` the shield 0..1, `stretch_x` how much wider
## than tall Puff's drawing is (a charge).
func step(radius: float, amount: float, stretch_x: float, dt: float) -> void:
	if dt <= 0.0:
		return
	_t += dt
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
	var size: float = radius * float(_cfg["ring_r"])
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


func _show_worn(size: float, amount: float, stretch_x: float) -> void:
	if amount <= 0.01:
		return
	var breathe: float = 1.0 + float(_cfg["breathe"]) * sin(TAU * float(_cfg["breathe_hz"]) * _t)
	var wave: float = float(_cfg["wobble"]) * sin(TAU * float(_cfg["wobble_hz"]) * _t)
	var grow: float = 1.0 + float(_cfg["refresh_grow"]) * _glow
	var look: Vector2 = Vector2(stretch_x * (1.0 + wave), 1.0 - wave) * breathe * grow
	var sprite: ArtSprite = _hit if _wobble_left > 0.0 else _worn
	var turn: float = deg_to_rad(float(_cfg["spin_deg_s"])) * _t if sprite == _worn else 0.0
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
	add_child(sprite)
	_looks[sprite] = look
	return sprite


func _all() -> Array[ArtSprite]:
	return [_worn, _hit, _break]
