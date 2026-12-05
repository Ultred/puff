class_name ShieldBubble
extends Node2D
## The Bubble Shield round Puff, drawn with the painted cut strips: the clean ring's looping wobble
## (art/approved/sprites/shield_ring_idle.png), the little bubbles gliding round its rim (ShieldRim), the speed teardrop
## with its in-betweens and bow wave (ShieldSpeedLook) and the hit and break (shield_painted_v2.png). Worn, it is a
## living soap bubble: a soft body on springs that lags behind Puff's travel, stretching along it and wobbling when he
## turns, bonks or changes size, with an uneven breath on top. As the run's speed feel rises it pulls out through the
## in-between drawings into the teardrop (its round front round Puff), the bow wave coming in near full speed, and back
## the same way as he slows. A hit it doesn't take (the warm-up's) dents it for a moment; the hit it takes flashes the
## dent with a squash, then the break plays once (bulge and crack, burst, last droplets) and fades, and it is gone. A
## shield taken while one is on gives a bright pulse instead of a second bubble. Sized round his whole drawn outline,
## spikes too, running ahead as he swells (ShieldFit); split into a back half under him and a front half over him
## (ShieldDepth); lighter in Mega. Driven only by the rig's step, so a pause or a hit-stop freezes it. Numbers and
## drawings: data/puff_rig.json "shield".

enum Phase { WORN, HIT, BREAK, GONE }

var phase: Phase = Phase.WORN
## The hit or break drawing on show, -1 when none.
var break_at: int = -1
## How many times the break has started since the last reset (a test counts it).
var breaks: int = 0
## How far the speed teardrop has taken over from the ring, 0..1, and how much bow wave shows.
var speed_blend: float = 0.0
var bow_amount: float = 0.0

var _cfg: Dictionary
## Holds the drawings; its transform is the soft body's stretch and lag.
var _body := Node2D.new()
var _rim := ShieldRim.new()
var _soft: ShieldSoftBody
var _soft_shape := Transform2D.IDENTITY
var _fit: ShieldFit
var _depth: ShieldDepth
var _up: bool = false
var _mega: float = 0.0
var _look: ShieldSpeedLook
var _break: FrameAnim
var _squash: Spring
var _t: float = 0.0
var _phase_t: float = 0.0
var _wobble_left: float = 0.0
var _glow: float = 0.0
var _fade_t: float = 0.0


## `back` is drawn before Puff: the back halves go there.
func setup(cfg: Dictionary, back: Node2D) -> void:
	_cfg = cfg
	_squash = Spring.new(cfg["squash"], 1.0)
	_soft = ShieldSoftBody.new(cfg["soft"])
	_fit = ShieldFit.new(cfg["fit"])
	add_child(_body)
	_look = ShieldSpeedLook.new(cfg, _body)
	_break = FrameAnim.of(cfg["break"], Vector2(1.0, 0.0))
	_body.add_child(_break)
	add_child(_rim)
	_rim.setup(cfg["rim"], cfg["mega"])
	_depth = ShieldDepth.new(cfg["depth"], self, back)
	var drawings: Array[ArtSprite] = _all()
	drawings.append(_look.bow)
	drawings.append_array(_rim.get_children())
	_depth.split(drawings)
	reset()


## No bubble and nothing half-played (a new run).
func reset() -> void:
	phase = Phase.WORN
	break_at = -1
	breaks = 0
	speed_blend = 0.0
	bow_amount = 0.0
	_t = 0.0
	_phase_t = 0.0
	_wobble_left = 0.0
	_glow = 0.0
	_fade_t = 0.0
	_up = false
	_mega = 0.0
	_squash.settle(1.0)
	_soft.reset()
	_fit.reset()
	_soft_shape = Transform2D.IDENTITY
	_body.transform = Transform2D.IDENTITY
	_rim.reset()
	_rim.step(Transform2D.IDENTITY, 0.0, 0.0, 0.0)
	_look.hide()
	_break.visible = false
	_depth.sync(Vector2.ZERO, 0.0)


## The bubble's drawings (ring, speed teardrop, the two in-between players, hit and break), for tests and probes; the
## rim bubbles and the bow wave are separate.
func sprites() -> Array[ArtSprite]:
	return _all()


## The little bubbles on the rim.
func rim() -> ShieldRim:
	return _rim


## The ring, in-betweens, teardrop and bow wave.
func speed_look() -> ShieldSpeedLook:
	return _look


## The bubble's size round Puff (need, size).
func fit() -> ShieldFit:
	return _fit


## The back-half twins (tests and probes).
func depth() -> ShieldDepth:
	return _depth


## A model event: data "on" names what it does to the bubble (break, wobble, refresh); others do nothing.
func react(event_name: String) -> void:
	var action: String = String((_cfg["on"] as Dictionary).get(event_name, ""))
	if not action.is_empty():
		call(action)


## The hit the shield takes: the dent drawing with a squash, then the break.
func take_hit() -> void:
	if phase != Phase.WORN:
		return
	phase = Phase.HIT
	_phase_t = 0.0
	_break.show_frame(0)
	breaks += 1
	_squash.kick(float(_cfg["hit_kick"]))


## A hit the shield doesn't take: the dent drawing for a moment and a wobble, while it is up.
func wobble() -> void:
	if phase == Phase.WORN and _up:
		_break.show_frame(0)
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
	elif phase == Phase.WORN and _up:
		_glow = 1.0
		_squash.kick(float(_cfg["refresh_kick"]))


## `outline` Puff's drawn silhouette in the shield's space, `amount` the shield 0..1, `stretch_x` how much wider than
## tall Puff's drawing is (a charge), `travel` Puff's way through the water (x forward speed, y down speed, each about
## -1 .. 1), `feel` the run's speed feel 0..1 (the teardrop takes over as it rises), `mega` 0..1 (a lighter bubble).
func step(outline: ShieldFit.Silhouette, amount: float, stretch_x: float, travel: Vector2, feel: float, mega: float,
		dt: float) -> void:
	if dt <= 0.0:
		return
	_t += dt
	_mega = mega
	var speed: Dictionary = _cfg["speed"]
	var want: float = smoothstep(float(speed["from"]), float(speed["full"]), feel)
	speed_blend = move_toward(speed_blend, want, float(speed["blend_per_s"]) * dt)
	var bow: Dictionary = _cfg["bow"]
	var bow_want: float = smoothstep(float(bow["from"]), float(bow["to"]), feel)
	bow_want *= smoothstep(float(bow["after_blend"]), 1.0, speed_blend)
	bow_amount = move_toward(bow_amount, bow_want, float(bow["per_s"]) * dt)
	_phase_t += dt
	_wobble_left = maxf(0.0, _wobble_left - dt)
	_glow = maxf(0.0, _glow - dt / float(_cfg["refresh_s"]))
	_squash.step(dt)
	_look.advance(dt)
	if phase == Phase.HIT and _phase_t >= float(_cfg["hit_s"]):
		phase = Phase.BREAK
		_phase_t = 0.0
		_break.play(1)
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
	_up = phase == Phase.WORN and amount > 0.01
	var look: Vector2 = Vector2(stretch_x, 1.0)
	if phase == Phase.WORN:
		look *= _breath() * (1.0 + float(_cfg["refresh_grow"]) * _glow)
	var profile: PackedFloat32Array = _look.rim_profile(speed_blend) if phase == Phase.WORN else ShieldFit.rim("ring")
	var size: float = _fit.step(outline, profile, _soft_shape, look, amount <= 0.01, dt, mega)
	look.y *= _fit.round
	_soft_shape = _soft.step(travel, size, dt)
	_body.transform = _soft_shape.translated(_fit.centre)
	_look.hide()
	_break.visible = false
	match phase:
		Phase.WORN:
			_show_worn(size, amount, look)
		Phase.HIT, Phase.BREAK:
			_show(_break, size, look, fade, 1.0 + float(_cfg["hit_bright"]) if phase == Phase.HIT else 1.0)
	break_at = _break.at if phase == Phase.HIT or phase == Phase.BREAK else -1
	var calm: float = amount * (1.0 - speed_blend) if _up and _wobble_left <= 0.0 else 0.0
	var squash: float = _squash.value
	_rim.step(_body.transform.scaled_local(look * Vector2(squash, 1.0 / squash) * size), size, calm, dt, _mega)
	_depth.sync(_body.transform.origin, size)


# The ring through its in-betweens to the teardrop (or the dent, in a wobble), brightened by a refresh.
func _show_worn(size: float, amount: float, look: Vector2) -> void:
	if not _up:
		return
	var alpha: float = float(_cfg["alpha"]) * amount
	var bright: float = 1.0 + float(_cfg["refresh_bright"]) * _glow
	var light: float = lerpf(1.0, float(_cfg["mega"]["alpha"]) / float(_cfg["alpha"]), _mega)
	if _wobble_left > 0.0:
		_show(_break, size, look, alpha * light, bright)
	else:
		var squash: float = _squash.value
		_look.show(size, look * Vector2(squash, 1.0 / squash), alpha, bright, speed_blend, bow_amount, _t, light)


# The hit and break drawings, with the squash spring on top (x and y inverse).
func _show(sprite: FrameAnim, size: float, look: Vector2, alpha: float, bright: float = 1.0) -> void:
	var squash: float = _squash.value
	var entry: Dictionary = _cfg["break"]
	var centre: Array = entry["centre"]
	ShieldSpeedLook.fit(sprite, float(entry["ring"]), Vector2(float(centre[0]), float(centre[1])), size,
		look * Vector2(squash, 1.0 / squash), alpha, bright)


func _all() -> Array[ArtSprite]:
	var out: Array[ArtSprite] = _look.sprites()
	out.append(_break)
	return out


# Two breaths at unrelated rates, x a little out of step with y, so the bubble never pulses like a machine.
func _breath() -> Vector2:
	var out := Vector2.ONE
	var lag: float = float(_cfg["breath_xy_phase"])
	for wave: Dictionary in _cfg["breath"]:
		var at: float = TAU * float(wave["hz"]) * _t
		out += float(wave["amp"]) * Vector2(sin(at), sin(at + lag))
	return out
