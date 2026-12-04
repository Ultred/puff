class_name StageBlend
extends RefCounted
## Puff's size drawings shown as one body that inflates: each seam between two size stages (from a stage's "leave"
## to its "enter" level; stages_of() makes them from a cut strip) is a band the continuous size walks through, and the
## two drawings cross-fade across it with the bigger one on top, so the inside never turns see-through. The fade is
## rate-capped ("blend.fade_per_s") and, when the size stops inside a band, settles on the nearer drawing, so a
## ghost never lingers. The frame the leading drawing changes, the rig hides it under a squash kick.

## Alpha per stage (index matches the stages list).
var weights := PackedFloat32Array()
## The stage whose drawing leads now.
var top: int = 0
## +1 on the frame the lead moved to a bigger drawing, -1 to a smaller one, else 0. A lead that turns back within
## "blend.flip_gap_s" (a quick tap reversing mid-fade) is not reported, so the rig never kicks twice in one fade.
var flipped: int = 0

var _bands: Array[Vector2] = []
var _fade_per_s: float
var _still_per_s: float
var _flip_gap_s: float
var _since_flip: float = INF
var _reported: int = 0
var _upper_in: float
var _lower_out: float
var _cut: bool = false
var _at: float = 0.0
var _last_a: float = 0.0


## The stages of a by-size strip ("puff.puffup"): its frames as poses "<anim>_<n>", small to big, each seam a band
## `band` wide either side of the size where the two frames meet (assets/cast/puff_anim/anims.json "size_range").
static func stages_of(id: String, band: float) -> Array:
	var out: Array = []
	var frames: Array = FrameAnim.anim(id)["frames"]
	for n: int in frames.size():
		var stage: Dictionary = {"pose": "%s_%d" % [id.get_slice(".", 1), n]}
		if n > 0:
			var seam: float = float(frames[n]["size_range"][0])
			stage["leave"] = seam - band
			stage["enter"] = seam + band
		out.append(stage)
	return out


## `stages` as stages_of() makes them; `blend` is data/puff_rig.json "blend". `cut` plays the frames as a flipbook
## (one at a time, following the size at once) instead of cross-fading them.
func _init(stages: Array, blend: Dictionary, cut: bool = false) -> void:
	_cut = cut
	for i: int in range(1, stages.size()):
		_bands.append(Vector2(float(stages[i]["leave"]), float(stages[i]["enter"])))
	_fade_per_s = float(blend["fade_per_s"])
	_still_per_s = float(blend["still_per_s"])
	_flip_gap_s = float(blend["flip_gap_s"])
	_upper_in = float(blend["upper_in"])
	_lower_out = float(blend["lower_out"])
	weights.resize(stages.size())


## Size `a` shown at once, on one drawing (a new run).
func reset(a: float) -> void:
	_at = roundf(_place(a))
	_last_a = a
	flipped = 0
	_since_flip = INF
	_show()
	_reported = top


func step(a: float, dt: float) -> void:
	flipped = 0
	if dt <= 0.0:
		return
	var aim: float = _place(a)
	# A size that has stopped inside a band settles on the nearer drawing instead of holding a double image.
	if absf(a - _last_a) / dt < _still_per_s:
		aim = roundf(aim)
	_last_a = a
	_at = roundf(aim) if _cut else move_toward(_at, aim, _fade_per_s * dt)
	_show()
	_since_flip += dt
	if top != _reported and _since_flip >= _flip_gap_s:
		flipped = signi(top - _reported)
		_reported = top
		_since_flip = 0.0


## Where size `a` sits on the stage scale: 1.3 is 30% of the way across the seam from stage 1 to stage 2.
func _place(a: float) -> float:
	var out: float = 0.0
	for i: int in _bands.size():
		var band: Vector2 = _bands[i]
		out += clampf((a - band.x) / maxf(band.y - band.x, 1.0e-4), 0.0, 1.0)
	return out


# The lower drawing stays solid until the upper one has faded in over it, then fades out underneath.
func _show() -> void:
	weights.fill(0.0)
	var low: int = clampi(floori(_at), 0, weights.size() - 1)
	var share: float = _at - low
	weights[low] = 1.0 - clampf((share - _lower_out) / (1.0 - _lower_out), 0.0, 1.0)
	if low + 1 < weights.size():
		weights[low + 1] = clampf(share / _upper_in, 0.0, 1.0)
	top = roundi(_at)
