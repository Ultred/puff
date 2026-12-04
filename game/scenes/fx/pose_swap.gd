class_name PoseSwap
extends RefCounted
## Swaps a character's whole-body pose as a cut hidden under a squash pulse, never a cross-fade (two different
## drawings at half alpha read as a ghost): squash in, swap on the peak, overshoot, settle. One swap in flight;
## a pose shown stays for `hold_s` unless an urgent (higher-priority) pose wants in.
## Timings from data, e.g. data/puff_rig.json "swap": {in_s, peak, over_s, over, settle_s, hold_s}.

## The pose on screen.
var shown: String = ""
## True on the frame the picture changed.
var swapped: bool = false

var _in_s: float
var _peak: float
var _over_s: float
var _over: float
var _settle_s: float
var _hold_s: float
var _t: float = -1.0
var _next: String = ""
var _held_s: float = 0.0


func _init(table: Dictionary) -> void:
	_in_s = float(table["in_s"])
	_peak = float(table["peak"])
	_over_s = float(table["over_s"])
	_over = float(table["over"])
	_settle_s = float(table["settle_s"])
	_hold_s = float(table["hold_s"])


## Shows `pose` at once, with no pulse (a new run).
func snap(pose: String) -> void:
	shown = pose
	_t = -1.0
	_held_s = INF
	swapped = false


## One frame. `wanted` is the pose wanted now; until the peak the pulse keeps retargeting to the latest one, so a
## wish that has gone by then swaps nothing. dt 0 (a hit-stop) never starts a swap.
func step(wanted: String, urgent: bool, dt: float) -> void:
	swapped = false
	_held_s += dt
	if _t < 0.0:
		if wanted == shown or dt <= 0.0 or (_held_s < _hold_s and not urgent):
			return
		_t = 0.0
	var before_peak: bool = _t < _in_s
	if before_peak:
		_next = wanted
	_t += dt
	if before_peak and _t >= _in_s and _next != shown:
		shown = _next
		swapped = true
		_held_s = 0.0
	if _t >= _in_s + _over_s + _settle_s:
		_t = -1.0


func busy() -> bool:
	return _t >= 0.0


## The pulse's squash along y (x takes the inverse, so the area holds): 1 at rest.
func squash() -> float:
	if _t < 0.0:
		return 1.0
	if _t < _in_s:
		var u: float = _t / _in_s
		return lerpf(1.0, _peak, u * u)
	if _t < _in_s + _over_s:
		return lerpf(_peak, _over, smoothstep(0.0, 1.0, (_t - _in_s) / _over_s))
	return lerpf(_over, 1.0, smoothstep(0.0, 1.0, (_t - _in_s - _over_s) / _settle_s))
