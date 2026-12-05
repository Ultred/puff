class_name PuffMotion
extends RefCounted
## The rig's continuous values: smoothed model readings, the always-on breath, reaction springs and tints.
## Reads the model, never writes it; reactions kick springs from wherever they are (R1, R3, R6, R7, R11).

## Shown radius (follows the model, Mega included).
var r: float
## The radius drawn: r through a spring, so growth settles with a little overshoot.
var drawn_r: float
## Size 0 (small) .. 1 (full) of the shown radius.
var a: float = 0.0
var swim: float = 0.0
## How fast Puff is sinking, 0 .. 1 of the top sink speed.
var sink: float = 0.0
## How fast Puff is rising, 0 .. 1 of the top rise speed.
var rise: float = 0.0
var flow: float = 0.0
## Forward speed 0..1 of swim_look.speed_ref.
var speed: float = 0.0
## Out of air: 1 while O2 is under the HUD's low level, eased.
var gasp: float = 0.0
var fever: float = 0.0
var mega: float = 0.0
## Mega let go (blasting forward rather than held), eased.
var dash: float = 0.0
var jet: float = 0.0
var flicker: float = 0.0
var flash: float = 0.0
var shield: float = 0.0
var faint: float = 0.0
## How much of the always-on layer still plays (it fades out on a faint instead of stopping).
var base: float = 1.0
var breath: float = 0.0
var jitter: float = 0.0
var squash: Spring
var wobble: Spring
var pitch: Spring
var size_spring: Spring
## True on a frame where a reaction kicked a spring (the pop test allows a fast change then).
var kicked: bool = false

var _cfg: Dictionary
var _base: Dictionary
var _smooth: Dictionary
var _radius_min: float
var _radius_max: float
var _max_rise: float
var _max_sink: float
var _speed_ref: float
var _low_o2: float
var _hit_stop: float = 0.0
var _fainting: bool = false
var _faint_s: float = 0.0
var _was_puffing: bool = false
var _was_swimming: bool = false


func _init(data: TuningData) -> void:
	_cfg = data.table("puff_rig")
	_base = _cfg["base"]
	_smooth = _cfg["smooth_s"]
	_radius_min = data.num("puff.size.radius_min")
	_radius_max = data.num("puff.size.radius_max")
	_max_rise = data.num("puff.swim.max_rise")
	_max_sink = data.num("puff.swim.max_sink")
	var springs: Dictionary = _cfg["springs"]
	squash = Spring.new(springs["squash"], 1.0)
	wobble = Spring.new(springs["wobble"], 0.0)
	pitch = Spring.new(_cfg["pitch"]["spring"], 0.0)
	size_spring = Spring.new(_cfg["size_spring"], _radius_min)
	_speed_ref = float(_cfg["swim_look"]["speed_ref"])
	_low_o2 = data.num("theme.hud.low_o2")
	r = _radius_min
	drawn_r = r


func reset(model: PuffModel) -> void:
	squash.settle(1.0)
	wobble.settle(0.0)
	pitch.settle(0.0)
	r = model.size.radius
	size_spring.settle(r)
	drawn_r = r
	_update_size()
	for value: String in [
		"swim", "sink", "rise", "flow", "speed", "gasp", "fever", "mega", "dash", "jet", "flicker", "flash", "shield",
		"faint",
	]:
		set(value, 0.0)
	base = 1.0
	_hit_stop = 0.0
	_fainting = false
	_faint_s = 0.0


## One drawn frame. Returns the rig's own delta: 0 during a hit-stop, which freezes springs and phases, then resumes.
func read(model: PuffModel, swim_held: bool, delta: float) -> float:
	kicked = false
	if _hit_stop > 0.0:
		_hit_stop -= delta
		return 0.0
	_ease_inputs(model, swim_held, delta)
	_press_kicks(model.puffing, swim_held)
	_step_faint(delta)
	_step_springs(model, delta)
	breath += TAU * float(_base["breath_hz"]) * delta
	jitter += TAU * float(_base["fever_jitter_hz"]) * delta
	flash = move_toward(flash, 0.0, float(_cfg["flash"]["decay_per_s"]) * delta)
	return delta


## A reaction from data/puff_rig.json "reactions", scaled by the event's own strength when it names one.
func react(reaction: Dictionary, event: Dictionary) -> void:
	var strength: float = strength_of(reaction, event)
	for key: String in ["squash", "wobble"]:
		if reaction.has(key):
			(get(key) as Spring).kick(float(reaction[key]) * strength)
			kicked = true
	flash = maxf(flash, float(reaction.get("flash", 0.0)))
	_hit_stop = maxf(_hit_stop, float(reaction.get("hit_stop_s", 0.0)))
	if reaction.get("faint", false):
		_fainting = true


## How hard an event hits: its "scale_by" value over "scale_ref", clamped; 1 when the reaction names none.
static func strength_of(reaction: Dictionary, event: Dictionary) -> float:
	if not reaction.has("scale_by"):
		return 1.0
	var value: float = float(event.get(StringName(reaction["scale_by"]), 0.0))
	return clampf(value / float(reaction["scale_ref"]), 0.3, 1.5)


func is_fainting() -> bool:
	return _fainting


## A base-layer wave: sin of a phase, faded with the layer.
func wave(phase: float) -> float:
	return sin(phase) * base


## A phase at a fixed rate, taken from the breath accumulator so it never jumps.
func clock(hz: float) -> float:
	return breath * hz / float(_base["breath_hz"])


func _ease_inputs(model: PuffModel, swim_held: bool, dt: float) -> void:
	var target_r: float = lerpf(model.size.radius, _radius_min, faint * float(_cfg["faint"]["shrink"]))
	# Capped in px and as a share of the size, so a jump in the model (Mega, or a hit-stop ending) arrives as motion.
	var step: float = minf(float(_cfg["radius_max_speed"]), r * float(_cfg["radius_max_growth"])) * dt
	r = clampf(_ease(r, target_r, "radius", dt), r - step, r + step)
	_update_size()
	swim = _ease(swim, 1.0 if swim_held else 0.0, "swim_on" if swim_held else "swim_off", dt)
	var falling: float = clampf(model.swim.vy / _max_sink, 0.0, 1.0) if not model.is_over else 0.0
	sink = _ease(sink, falling, "swim_off", dt)
	var rising: float = clampf(-model.swim.vy / _max_rise, 0.0, 1.0) if not model.is_over else 0.0
	rise = _ease(rise, rising, "swim_on", dt)
	flow = _ease(flow, float(model.flow.level), "flow", dt)
	speed = _ease(speed, clampf(model.speed / _speed_ref, 0.0, 1.0), "swim_off", dt)
	var low: bool = model.oxygen.level < model.oxygen.capacity * _low_o2 and not model.is_over
	gasp = _ease(gasp, 1.0 if low else 0.0, "gasp", dt)
	fever = _ease(fever, 1.0 if model.flow.is_fever() else 0.0, "fever", dt)
	mega = _ease(mega, smoothstep(0.0, float(_cfg["mega"]["fade_share"]), model.mega.share()), "mega", dt)
	var dashing: bool = model.mega.is_active() and not model.puffing and not model.is_over
	dash = _ease(dash, 1.0 if dashing else 0.0, "dash", dt)
	jet = _ease(jet, model.boost.jet, "jet", dt)
	flicker = _ease(flicker, 1.0 if model.warm_up.is_invulnerable() else 0.0, "flicker", dt)
	# A run that ends (a faint, a catch) lets the bubble fade out quietly; only the hit it takes breaks it.
	shield = _ease(shield, 1.0 if model.has_shield and not model.is_over else 0.0, "shield", dt)


func _update_size() -> void:
	a = clampf((r - _radius_min) / (_radius_max - _radius_min), 0.0, 1.0)


# Anticipation: a small squash the moment a thumb goes down, before the size or swim catches up.
func _press_kicks(puffing: bool, swimming: bool) -> void:
	var press: Dictionary = _cfg["press"]
	if puffing and not _was_puffing:
		squash.kick(float(press["puff_squash"]))
		kicked = true
	if swimming and not _was_swimming:
		squash.kick(float(press["swim_squash"]))
		kicked = true
	_was_puffing = puffing
	_was_swimming = swimming


func _step_faint(dt: float) -> void:
	if not _fainting:
		return
	var cfg: Dictionary = _cfg["faint"]
	_faint_s += dt
	faint = smoothstep(0.0, 1.0, _faint_s / float(cfg["s"]))
	base = 1.0 - clampf(_faint_s / float(cfg["base_fade_s"]), 0.0, 1.0)


func _step_springs(model: PuffModel, dt: float) -> void:
	var cfg: Dictionary = _cfg["pitch"]
	var vy: float = model.swim.vy if not model.is_over else 0.0
	var tilt: float = float(cfg["up_deg"]) * -vy / _max_rise if vy < 0.0 else float(cfg["down_deg"]) * vy / _max_sink
	pitch.target = tilt * base
	# A big Puff answers slower: the pitch spring loosens with size instead of switching to a heavy pose.
	pitch.set_freq(lerpf(float(cfg["spring"]["freq"]), float(cfg["big_freq"]), a))
	squash.target = 1.0 + jet * float(_cfg["jet_stretch"])
	size_spring.target = r
	for spring: Spring in [pitch, squash, wobble, size_spring]:
		spring.step(dt)
	drawn_r = size_spring.value


func _ease(value: float, target: float, key: String, dt: float) -> float:
	var tau: float = float(_smooth[key])
	return value + (target - value) * (1.0 - exp(-dt / tau)) if tau > 0.0 else target
