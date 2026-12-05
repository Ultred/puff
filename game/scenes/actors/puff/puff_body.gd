class_name PuffBody
extends RefCounted
## Puff's body as one continuous drawing: the puff-up strip's frames blended by size (StageBlend), and, the moment a
## big puff is let go (into a boost), the deflate strip's frames as a flipbook following the same shrinking size until
## he is small again or puffs, then handed back. Both sets are scaled to the same radius, so a frame never jumps
## against the hitbox. A whole-body swap ("poses.swaps": Mega's fierce Puff, the charging Puff, FEVER's happy wiggle,
## a strip of drawings looped at its "fps") takes over from all of
## them while its motion values hold (each with enter and leave levels; the first that holds wins) and is cut to and
## from, as the rig hides the cut in a squash.
## Strips and numbers: data/puff_rig.json "poses" (strip, band, deflate, swaps) and "blend".

## The puff-up frames' pose names, small to big.
var stages: Array[String] = []
## The deflate frames' pose names, small to big.
var deflate: Array[String] = []
## Every whole-body swap's pose names (each once), for building the poses.
var swaps: Array[String] = []
## How much wider than its ball the shown drawing is drawn (a swap's "stretch_x", else 1).
var stretch_x: float = 1.0
## The frame that leads now.
var lead: String = ""
## +1 / -1 on a frame the puff-up's lead grew or shrank (the rig hides it in a squash), else 0.
var flipped: int = 0
## True on a frame the deflate flipbook started, ended or showed its next drawing (a drawn animation, not a state), or
## a whole-body swap came on or went.
var played: bool = false

var _grow: StageBlend
var _shrink: StageBlend
var _cfg: Dictionary
var _on: bool = false
var _was_puffing: bool = false
var _mix: float = 0.0
var _swap_cfg: Array
var _swap: int = -1
## Per swap entry, its drawings' pose names in play order.
var _swap_frames: Array = []
var _frame: int = 0
var _frame_t: float = 0.0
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
	_swap_cfg = rules["swaps"]
	_hold_s = float(rules["swap_hold_s"])
	for entry: Dictionary in _swap_cfg:
		var strip: String = String(entry["strip"])
		var names: Array[String] = []
		for n: int in (FrameAnim.anim(strip)["frames"] as Array).size():
			names.append("%s_%d" % [strip.get_slice(".", 1), n])
			if not swaps.has(names[n]):
				swaps.append(names[n])
		_swap_frames.append(names)


## Size `a` on the puff-up frames at once (a new run).
func reset(a: float) -> void:
	_grow.reset(a)
	_shrink.reset(a)
	_on = false
	_was_puffing = false
	_mix = 0.0
	_swap = -1
	_since_cut = INF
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
	var was_swap: int = _swap
	_since_cut += dt
	_step_swap(m)
	if _swap != was_swap:
		played = true
		flipped = 1 if _swap >= 0 else -1
		_frame = 0
		_frame_t = 0.0
	elif _swap >= 0 and _step_frame(dt):
		# The loop's next drawing is a drawn animation, like the deflate flipbook, not a new picture.
		played = true
	elif _swap >= 0 or _since_cut < _hold_s:
		# Under a swap, or just after a cut, a size frame changing behind it is not a new picture.
		flipped = 0
	if flipped != 0:
		_since_cut = 0.0
	if _swap >= 0:
		lead = _swap_frames[_swap][_frame]
	stretch_x = float(_swap_cfg[_swap].get("stretch_x", 1.0)) if _swap >= 0 else 1.0


## How much of pose `name` shows (0 when it is no body frame).
func alpha_of(name: String) -> float:
	if _swap >= 0:
		return 1.0 if name == lead else 0.0
	# The deflate frames draw on top: they fade in over a solid body, which then fades out under them.
	var i: int = stages.find(name)
	if i >= 0:
		return _grow.weights[i] * (1.0 - clampf((_mix - 0.4) / 0.6, 0.0, 1.0))
	i = deflate.find(name)
	return _shrink.weights[i] * clampf(_mix / 0.6, 0.0, 1.0) if i >= 0 else 0.0


# The first swap whose values all hold; a swap waits "swap_hold_s" after any cut, so two never come close together.
func _step_swap(m: PuffMotion) -> void:
	if _since_cut < _hold_s:
		return
	var want: int = -1
	for i: int in _swap_cfg.size():
		var entry: Dictionary = _swap_cfg[i]
		if _holds(m, entry["when"], i == _swap, 1.0) and _holds(m, entry.get("below", {}), i == _swap, -1.0):
			want = i
			break
	if want != _swap:
		_swap = want
		_since_cut = 0.0


# Every motion value named is past its enter level (or, for the swap on now, still past its leave level): above it
# for side 1 ("when"), below it for side -1 ("below").
static func _holds(m: PuffMotion, when: Dictionary, on: bool, side: float) -> bool:
	for key: String in when:
		var levels: Array = when[key]
		if (float(m.get(key)) - float(levels[1] if on else levels[0])) * side < 0.0:
			return false
	return true


# The looping swap's clock; true on the step it shows its next drawing.
func _step_frame(dt: float) -> bool:
	var fps: float = float(_swap_cfg[_swap].get("fps", 0.0))
	var frames: int = (_swap_frames[_swap] as Array).size()
	if fps <= 0.0 or frames < 2:
		return false
	_frame_t += dt
	if _frame_t < 1.0 / fps:
		return false
	_frame_t -= 1.0 / fps
	_frame = (_frame + 1) % frames
	return true
