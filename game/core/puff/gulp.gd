class_name Gulp
extends RefCounted
## Pulls nearby bubbles toward Puff's mouth while puffing (wider the bigger Puff is) and finds the ones it swallows.

## The rising note of the last gulp: quick gulps climb the scale, a pause starts it again.
var note: int = 0

var _note_timer: float = 0.0
var _pull_base: float
var _pull_per_size: float
var _rate: float
var _rate_near: float
var _mouth_share: float
var _touch_gap: float
var _note_window: float
var _note_max: int


func _init(tuning: TuningData) -> void:
	_pull_base = tuning.num("puff.gulp.pull_base")
	_pull_per_size = tuning.num("puff.gulp.pull_per_size")
	_rate = tuning.num("puff.gulp.pull_rate")
	_rate_near = tuning.num("puff.gulp.pull_rate_near")
	_mouth_share = tuning.num("puff.gulp.mouth_radius_share")
	_touch_gap = tuning.num("puff.gulp.touch_gap")
	_note_window = tuning.num("puff.gulp.note_window_s")
	_note_max = tuning.whole("puff.gulp.note_max")


## How far bubbles are pulled from; 0 when Puff isn't puffing (Mega always pulls as if fully puffed).
func reach(size_amount: float, puffing: bool, mega: bool) -> float:
	if not (puffing or mega):
		return 0.0
	return _pull_base + _pull_per_size * maxf(size_amount, 1.0 if mega else 0.0)


## Moves each bubble within reach toward the mouth (in place) and returns the indices of those that touch Puff.
func pull(
	positions: Array[Vector2], radii: PackedFloat32Array, centre: Vector2, radius: float, pull_reach: float, dt: float
) -> PackedInt32Array:
	var mouth: Vector2 = centre + Vector2(radius * _mouth_share, 0.0)
	var swallowed: PackedInt32Array = PackedInt32Array()
	for i: int in positions.size():
		var bubble: Vector2 = positions[i]
		var gap: float = bubble.distance_to(mouth)
		if gap < pull_reach:
			var k: float = minf(1.0, dt * (_rate + _rate_near * (1.0 - gap / pull_reach)))
			bubble += (mouth - bubble) * k
			positions[i] = bubble
		if bubble.distance_to(centre) < radius + radii[i] + _touch_gap:
			swallowed.append(i)
	return swallowed


func next_note() -> int:
	note = mini(_note_max, note + 1) if _note_timer > 0.0 else 0
	_note_timer = _note_window
	return note


func tick(dt: float) -> void:
	_note_timer = maxf(0.0, _note_timer - dt)
