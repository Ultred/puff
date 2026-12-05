class_name ShieldBow
extends RefCounted
## The speed teardrop's own bow wave: a wide soft arc of pushed water that rides just ahead of its nose, only with the
## shield and only when Puff is really fast. It eases in, breathes, drifts a little forward and back, sways with Puff's
## pitch, shimmers, and flares for a moment when the speed jumps. A gentle slow-down fades it out; a sudden stop, a
## bump or a hit on the shield breaks it up once (its curled lip splits into pieces and droplets that drift on ahead)
## and it stays away until that has played. Numbers: data/puff_rig.json "shield.bow".

## The arc's loop and its break-up, drawn under the bubble's other drawings and over Puff.
var anim: FrameAnim
var broke: FrameAnim
## How much of the wave shows, 0..1 (eased before it is drawn).
var amount: float = 0.0
## True while the break-up plays.
var breaking: bool = false

var _cfg: Dictionary
var _t: float = 0.0
var _flare: float = 0.0
var _feel: float = 0.0
var _break_t: float = 0.0
## The last drawn pose, which the break-up carries on from: x (ring radii), y (radii), height (radii), turn, alpha.
var _held: Dictionary = {"x": 0.0, "y": 0.0, "high": 0.0, "turn": 0.0, "alpha": 0.0}


func _init(cfg: Dictionary, parent: Node2D) -> void:
	_cfg = cfg
	anim = FrameAnim.of(cfg, Vector2(0.0, 1.0))
	# The break-up is cut at the same pixel scale as the loop, so it is sized by their drawings' heights.
	var loop_high: float = float(FrameAnim.anim(String(cfg["anim"]))["size"][1])
	var ratio: float = float(FrameAnim.anim(String(cfg["break_anim"]))["size"][1]) / loop_high
	broke = FrameAnim.of({"anim": cfg["break_anim"], "fps": cfg["break_fps"]}, Vector2(0.0, ratio))
	for sprite: FrameAnim in [anim, broke]:
		sprite.visible = false
		parent.add_child(sprite)
		parent.move_child(sprite, 0)


func reset() -> void:
	amount = 0.0
	breaking = false
	_t = 0.0
	_flare = 0.0
	_feel = 0.0
	_break_t = 0.0
	hide()


## `feel` the run's speed feel, `blend` the teardrop's share; a quick rise in `feel` (a boost) sets off the flare, a
## quick fall (a sudden stop) the break-up.
func step(feel: float, blend: float, dt: float) -> void:
	var rate: float = (feel - _feel) / dt
	_feel = feel
	_t += dt
	if breaking:
		_break_t += dt
		broke.advance(dt)
		if not broke.is_playing():
			breaking = false
			amount = 0.0
		return
	if -rate >= float(_cfg["stop_rate"]):
		break_up()
	var want: float = smoothstep(float(_cfg["from"]), float(_cfg["to"]), feel)
	want *= smoothstep(float(_cfg["after_blend"]), 1.0, blend)
	amount = move_toward(amount, want, float(_cfg["per_s" if want > amount else "out_per_s"]) * dt)
	var flare: Dictionary = _cfg["flare"]
	if rate >= float(flare["rate"]) and _flare <= 0.0:
		_flare = 1.0
	_flare = maxf(0.0, _flare - dt / float(flare["s"]))
	anim.advance(dt)


## The wave breaks up, if it shows: the break-up plays once from where it hangs, and nothing else until it is done.
func break_up() -> void:
	if breaking or amount < float(_cfg["min_break"]):
		return
	breaking = true
	_break_t = 0.0
	broke.play(0)


func hide() -> void:
	anim.visible = false
	broke.visible = false


## Drawn in the bubble's space: `size` its radius, `stretch` its look, `front` the teardrop's nose (ring radii, from
## the rim profile), `pitch` Puff's way up or down (-1 .. 1), `share` how much of the shield shows (its fade, Mega's
## lighter bubble).
func show(size: float, stretch: Vector2, front: float, pitch: float, share: float) -> void:
	if breaking:
		_show_break(size, stretch, share)
		return
	var eased: float = smoothstep(0.0, 1.0, amount)
	var flare: Dictionary = _cfg["flare"]
	var alpha: float = float(_cfg["alpha"]) + float(flare["alpha"]) * sin(PI * (1.0 - _flare)) + _wave(_cfg["shimmer"])
	alpha *= eased
	anim.visible = alpha * share > 0.005
	if not anim.visible:
		return
	var grow: float = lerpf(float(_cfg["scale_from"]), 1.0, eased) * (1.0 + _wave(_cfg["breath"]))
	# The drawing hangs on its inner edge, so the gap past the nose is where that edge sits whatever scale it breathes at.
	_held = {"x": front + float(_cfg["gap_r"]) + _wave(_cfg["drift"]), "y": pitch * float(_cfg["sway_r"]),
		"high": float(_cfg["height_r"]) * grow, "turn": deg_to_rad(pitch * float(_cfg["tilt_deg"])), "alpha": alpha}
	_place(anim, size, stretch, 0.0, alpha * share)


# The break-up goes on where the wave hung and drifts ahead a little over its run, never sticking to Puff.
func _show_break(size: float, stretch: Vector2, share: float) -> void:
	var run: float = float(broke.count()) / float(_cfg["break_fps"])
	_place(broke, size, stretch, float(_cfg["break_drift_r"]) * minf(_break_t / run, 1.0), float(_held["alpha"]) * share)


func _place(sprite: FrameAnim, size: float, stretch: Vector2, drift: float, alpha: float) -> void:
	sprite.visible = true
	sprite.pose(Vector2.ONE * float(_held["high"]) * size, float(_held["turn"]),
		Vector2((float(_held["x"]) + drift) * size * stretch.x, float(_held["y"]) * size * stretch.y))
	sprite.modulate = Color(1.0, 1.0, 1.0, alpha)


# A sum of sines at their own rates (amp, hz), so nothing pulses like a machine.
func _wave(waves: Array) -> float:
	var out: float = 0.0
	for w: Dictionary in waves:
		out += float(w["amp"]) * sin(TAU * float(w["hz"]) * _t)
	return out
