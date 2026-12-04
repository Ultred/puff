class_name PuffBody
extends RefCounted
## Puff's body as one continuous drawing: the puff-up strip's frames blended by size (StageBlend), and, the moment a
## big puff is let go (into a boost), the deflate strip's frames as a flipbook following the same shrinking size until
## he is small again or puffs, then handed back. Both sets are scaled to the same radius, so a frame never jumps
## against the hitbox.
## Strips and numbers: data/puff_rig.json "poses" (strip, band, deflate) and "blend".

## The puff-up frames' pose names, small to big (each carries a face).
var stages: Array[String] = []
## The deflate frames' pose names, small to big.
var deflate: Array[String] = []
## The frame that leads now.
var lead: String = ""
## +1 / -1 on a frame the puff-up's lead grew or shrank (the rig hides it in a squash), else 0.
var flipped: int = 0
## True on a frame the deflate flipbook started, ended or showed its next drawing (a drawn animation, not a state).
var played: bool = false

var _grow: StageBlend
var _shrink: StageBlend
var _cfg: Dictionary
var _on: bool = false
var _was_puffing: bool = false
var _mix: float = 0.0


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


## Size `a` on the puff-up frames at once (a new run).
func reset(a: float) -> void:
	_grow.reset(a)
	_shrink.reset(a)
	_on = false
	_was_puffing = false
	_mix = 0.0
	lead = stages[_grow.top]
	flipped = 0
	played = false


func step(a: float, puffing: bool, dt: float) -> void:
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


## How much of pose `name` shows (0 when it is no body frame).
func alpha_of(name: String) -> float:
	# The deflate frames draw on top: they fade in over a solid body, which then fades out under them.
	var i: int = stages.find(name)
	if i >= 0:
		return _grow.weights[i] * (1.0 - clampf((_mix - 0.4) / 0.6, 0.0, 1.0))
	i = deflate.find(name)
	return _shrink.weights[i] * clampf(_mix / 0.6, 0.0, 1.0) if i >= 0 else 0.0
