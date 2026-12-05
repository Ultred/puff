class_name PuffBody
extends RefCounted
## Puff's body as one continuous drawing: the puff-up strip's frames blended by size (StageBlend), and, the moment a
## big puff is let go (into a boost), the deflate strip's frames as a flipbook following the same shrinking size until
## he is small again or puffs, then handed back. Both sets are scaled to the same radius, so a frame never jumps
## against the hitbox. A whole-body swap (BodySwaps: Mega's fierce and charging Puff, the FEVER loops, with drawn
## hand-overs between them) takes over from all of them while its motion values hold, and is cut to and from, as the
## rig hides the cut in a squash.
## Strips and numbers: data/puff_rig.json "poses" (strip, band, deflate, swaps, bridges) and "blend".

## The puff-up frames' pose names, small to big.
var stages: Array[String] = []
## The deflate frames' pose names, small to big.
var deflate: Array[String] = []
## Every whole-body swap's and hand-over's pose names (each once), for building the poses.
var swaps: Array[String] = []
## A looping swap's glide on top of its drawings: a tilt (degrees), a bob (a share of the radius) and a squash.
var glide_tilt_deg: float = 0.0
var glide_bob: float = 0.0
var glide_squash: float = 0.0
## How much wider than its ball the shown drawing is drawn (a swap's "stretch_x", else 1).
var stretch_x: float = 1.0
## The frame that leads now.
var lead: String = ""
## +1 / -1 on a frame the puff-up's lead grew or shrank (the rig hides it in a squash), else 0.
var flipped: int = 0
## True on a frame the deflate flipbook started, ended or showed its next drawing (a drawn animation, not a state), or
## a whole-body swap came on, went or showed its next drawing.
var played: bool = false

var _grow: StageBlend
var _shrink: StageBlend
var _swaps: BodySwaps
var _variants: BodyVariants
var _full_a: float
var _cfg: Dictionary
var _on: bool = false
var _was_puffing: bool = false
var _mix: float = 0.0
var _since_cut: float = INF
var _hold_s: float


func _init(cfg: Dictionary) -> void:
	var rules: Dictionary = cfg["poses"]
	_cfg = rules["deflate"]
	var grow: Array = StageBlend.stages_of(String(rules["strip"]), float(rules["band"]))
	var shrink: Array = StageBlend.stages_of(String(_cfg["strip"]), float(rules["band"]))
	for stage: Dictionary in grow:
		stages.append(String(stage["pose"]))
	for stage: Dictionary in shrink:
		deflate.append(String(stage["pose"]))
	_grow = StageBlend.new(grow, cfg["blend"])
	_shrink = StageBlend.new(shrink, cfg["blend"], bool(_cfg["flipbook"]))
	_swaps = BodySwaps.new(rules)
	swaps = _swaps.names
	_variants = BodyVariants.new(rules)
	for name: String in _variants.names:
		if not swaps.has(name):
			swaps.append(name)
	_full_a = float(rules["full_a"])
	_hold_s = float(rules["swap_hold_s"])


## Size `a` on the puff-up frames at once (a new run).
func reset(a: float) -> void:
	_grow.reset(a)
	_shrink.reset(a)
	_swaps.reset()
	_variants.reset()
	_on = false
	_was_puffing = false
	_mix = 0.0
	_since_cut = INF
	glide_tilt_deg = 0.0
	glide_bob = 0.0
	glide_squash = 0.0
	stretch_x = 1.0
	lead = stages[_grow.top]
	flipped = 0
	played = false


func step(m: PuffMotion, puffing: bool, dt: float) -> void:
	var a: float = m.a
	if _was_puffing and not puffing and a >= float(_cfg["min_a"]) and dt > 0.0:
		_on = true
		_shrink.reset(a)
	elif _on and (puffing or a <= float(_cfg["until_a"])):
		_on = false
	_was_puffing = puffing
	_grow.step(a, dt)
	var was := Vector2(_shrink.top, _mix)
	_shrink.step(a, dt)
	_mix = move_toward(_mix, 1.0 if _on else 0.0, float(_cfg["fade_per_s"]) * dt)
	# The flipbook's start and end are cuts too (inside the boost's own stretch), so no two drawings ghost.
	played = (_mix > 0.0 or was.y > 0.0) and Vector2(_shrink.top, _mix) != was
	flipped = _grow.flipped if _mix < 0.5 else 0
	lead = deflate[_shrink.top] if _mix >= 0.5 else stages[_grow.top]
	_since_cut += dt
	# A swap waits "swap_hold_s" after any cut, so two never come close together.
	var flags: Dictionary = {"inflating": puffing and a < _full_a, "deflating": _mix >= 0.5}
	_swaps.step(m, dt, _since_cut >= _hold_s, flags)
	_variants.step(m)
	if _swaps.changed != 0:
		played = true
		flipped = _swaps.changed
	elif _swaps.drew:
		played = true
	elif _swaps.on or _since_cut < _hold_s:
		# Under a swap, or just after a cut, a size frame changing behind it is not a new picture.
		flipped = 0
	if _variants.changed:
		# Into or out of a variant (FEVER on or off): the same size step's other painting, cut inside a squash.
		played = true
		flipped = 1
	if flipped != 0:
		_since_cut = 0.0
	if _swaps.on:
		lead = _swaps.lead
	lead = _variants.shown(lead)
	stretch_x = _swaps.stretch_x
	glide_tilt_deg = _swaps.glide_tilt_deg
	glide_bob = _swaps.glide_bob
	glide_squash = _swaps.glide_squash


## How much of pose `name` shows (0 when it is no body frame).
func alpha_of(name: String) -> float:
	if _swaps.on:
		return 1.0 if name == lead else 0.0
	# A variant drawing shows with its plain drawing's weight; a plain one it stands in for doesn't show.
	name = _variants.source(name)
	# The deflate frames draw on top: they fade in over a solid body, which then fades out under them.
	var i: int = stages.find(name)
	if i >= 0:
		return _grow.weights[i] * (1.0 - clampf((_mix - 0.4) / 0.6, 0.0, 1.0))
	i = deflate.find(name)
	return _shrink.weights[i] * clampf(_mix / 0.6, 0.0, 1.0) if i >= 0 else 0.0
