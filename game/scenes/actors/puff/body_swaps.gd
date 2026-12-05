class_name BodySwaps
extends RefCounted
## PuffBody's whole-body swaps ("poses.swaps": Mega's fierce Puff, the charging Puff, the FEVER loops): the first
## entry whose motion values hold (each with enter and leave levels, "when" above them, "below" under them) takes over
## from the size drawings. A swap may be a strip looped at its "fps" with a "glide" of tilt, bob and squash on top in
## step with the loop. Going from one swap to another that has a drawn hand-over ("poses.bridges": charge to fierce),
## its frames play once between them, backwards for the way back, while the stretch eases from one to the other.

## Every swap's and bridge's pose names (each once), for building the poses.
var names: Array[String] = []
## True while a swap shows.
var on: bool = false
## +1 on the step a swap came on or changed, -1 on the step the last one went, else 0.
var changed: int = 0
## True on a step a loop or a hand-over showed its next drawing (a drawn animation, not a new picture).
var drew: bool = false
## The drawing on show while on.
var lead: String = ""
## How much wider than its ball the shown drawing is drawn (a swap's "stretch_x", else 1).
var stretch_x: float = 1.0
## The glide now: a tilt (degrees), a bob (a share of the radius, + down) and a squash (+ wider).
var glide_tilt_deg: float = 0.0
var glide_bob: float = 0.0
var glide_squash: float = 0.0

var _cfg: Array
var _bridges: Array
var _frames: Array = []
var _swap: int = -1
var _frame: int = 0
var _frame_t: float = 0.0
var _glide: Dictionary = {}
var _glide_mix: float = 0.0
var _glide_at: float = 0.0
var _bridge: Array[String] = []
var _bridge_at: int = 0
var _bridge_t: float = 0.0
var _bridge_fps: float = 0.0
var _bridge_stretch := Vector2.ONE


func _init(rules: Dictionary) -> void:
	_cfg = rules["swaps"]
	_bridges = rules.get("bridges", [])
	for entry: Dictionary in _cfg:
		_frames.append(_strip_poses(String(entry["strip"])))
	for bridge: Dictionary in _bridges:
		_add_names(_strip_poses(String(bridge["strip"])))
	for frames: Array[String] in _frames:
		_add_names(frames)


func reset() -> void:
	_swap = -1
	on = false
	changed = 0
	drew = false
	_glide_mix = 0.0
	_bridge.clear()
	glide_tilt_deg = 0.0
	glide_bob = 0.0
	glide_squash = 0.0
	stretch_x = 1.0


## `may_change` false (just after a cut) holds the swap as it is. `flags` are the body's own states (inflating,
## deflating) a swap may be kept off by ("not_while").
func step(m: PuffMotion, dt: float, may_change: bool, flags: Dictionary = {}) -> void:
	var was: int = _swap
	if may_change:
		_swap = _wanted(m, flags)
	on = _swap >= 0
	changed = 0
	drew = false
	if _swap != was:
		changed = 1 if on else -1
		_frame = 0
		_frame_t = 0.0
		_start_bridge(was)
		if on and _glide_mix > 0.0 and (_cfg[_swap] as Dictionary).has("glide"):
			# From one gliding loop to another (small FEVER to big): pick up at the same point of the wave, so the
			# tilt, bob and squash carry straight across the cut.
			var at: float = _glide_at * (_frames[_swap] as Array).size()
			_frame = int(at) % (_frames[_swap] as Array).size()
			_frame_t = (at - floorf(at)) / float(_cfg[_swap].get("fps", 1.0))
	elif not _bridge.is_empty():
		drew = _step_bridge(dt)
	elif on:
		drew = _step_frame(dt)
	stretch_x = float(_cfg[_swap].get("stretch_x", 1.0)) if on else 1.0
	if on:
		lead = _frames[_swap][_frame]
	if not _bridge.is_empty():
		lead = _bridge[_bridge_at]
		var k: float = (_bridge_at + _bridge_t * _bridge_fps) / float(_bridge.size())
		stretch_x = lerpf(_bridge_stretch.x, _bridge_stretch.y, smoothstep(0.0, 1.0, k))
	_step_glide(dt)


# The first swap whose values all hold and that none of the body's states it names keeps off.
func _wanted(m: PuffMotion, flags: Dictionary) -> int:
	for i: int in _cfg.size():
		var entry: Dictionary = _cfg[i]
		if not holds(m, entry["when"], i == _swap, 1.0) or not holds(m, entry.get("below", {}), i == _swap, -1.0):
			continue
		if (entry.get("not_while", []) as Array).any(func(flag: String) -> bool: return flags.get(flag, false)):
			continue
		return i
	return -1


# Every motion value named is past its enter level (or, for the swap on now, still past its leave level): above it
# for side 1 ("when"), below it for side -1 ("below").
static func holds(m: PuffMotion, when: Dictionary, held: bool, side: float) -> bool:
	for key: String in when:
		var levels: Array = when[key]
		if (float(m.get(key)) - float(levels[1] if held else levels[0])) * side < 0.0:
			return false
	return true


# The looping swap's clock; true on the step it shows its next drawing.
func _step_frame(dt: float) -> bool:
	var fps: float = float(_cfg[_swap].get("fps", 0.0))
	var count: int = (_frames[_swap] as Array).size()
	if fps <= 0.0 or count < 2:
		return false
	_frame_t += dt
	if _frame_t < 1.0 / fps:
		return false
	_frame_t -= 1.0 / fps
	_frame = (_frame + 1) % count
	return true


# The glide follows the loop's own clock (one wave per loop); a swap with none, or none on, eases it back to rest.
func _step_glide(dt: float) -> void:
	var gliding: bool = on and (_cfg[_swap] as Dictionary).has("glide")
	if gliding:
		_glide = _cfg[_swap]["glide"]
	if _glide.is_empty():
		return
	_glide_mix = move_toward(_glide_mix, 1.0 if gliding else 0.0, dt / float(_glide["ease_s"]))
	if gliding:
		var fps: float = float(_cfg[_swap].get("fps", 1.0))
		_glide_at = (_frame + _frame_t * fps) / (_frames[_swap] as Array).size()
	var wave: float = sin(TAU * _glide_at)
	glide_tilt_deg = float(_glide["tilt_deg"]) * wave * _glide_mix
	glide_bob = float(_glide["bob_r"]) * sin(TAU * _glide_at * 2.0) * _glide_mix
	glide_squash = float(_glide["squash"]) * cos(TAU * _glide_at * 2.0) * _glide_mix


# A swap from `was` to the one on now that a bridge joins (either way round) starts its hand-over.
func _start_bridge(was: int) -> void:
	_bridge.clear()
	if was < 0 or _swap < 0:
		return
	var from: String = String(_cfg[was]["strip"])
	var to: String = String(_cfg[_swap]["strip"])
	for bridge: Dictionary in _bridges:
		var forward: bool = String(bridge["from"]) == from and String(bridge["to"]) == to
		if forward or (String(bridge["from"]) == to and String(bridge["to"]) == from):
			_bridge = _strip_poses(String(bridge["strip"]))
			if not forward:
				_bridge.reverse()
			_bridge_at = 0
			_bridge_t = 0.0
			_bridge_fps = float(bridge["fps"])
			var start: float = float(_cfg[was].get("stretch_x", 1.0))
			_bridge_stretch = Vector2(start, float(_cfg[_swap].get("stretch_x", 1.0)))
			return


# The hand-over's clock; true on a step it shows its next drawing. Once its last drawing has had its time it ends.
func _step_bridge(dt: float) -> bool:
	_bridge_t += dt
	if _bridge_t < 1.0 / _bridge_fps:
		return false
	_bridge_t -= 1.0 / _bridge_fps
	_bridge_at += 1
	if _bridge_at >= _bridge.size():
		_bridge.clear()
	return true


static func _strip_poses(strip: String) -> Array[String]:
	var out: Array[String] = []
	for n: int in (FrameAnim.anim(strip)["frames"] as Array).size():
		out.append("%s_%d" % [strip.get_slice(".", 1), n])
	return out


func _add_names(more: Array[String]) -> void:
	for name: String in more:
		if not names.has(name):
			names.append(name)
