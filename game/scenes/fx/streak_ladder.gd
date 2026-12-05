class_name StreakLadder
extends RefCounted
## The rising pitch of a pickup chime: each pickup inside `gap_s` of the last climbs one step (up to `max_steps`), a
## longer pause starts again at the bottom. Times are the caller's clock, so it never reads one itself.

var step: int = -1

var _gap_s: float
var _semitones: float
var _max_steps: int
var _last_s: float = -1.0e9


func _init(gap_s: float, step_semitones: float, max_steps: int) -> void:
	_gap_s = gap_s
	_semitones = step_semitones
	_max_steps = max_steps


## Counts a pickup at `now_s` and returns its pitch scale; `jitter` (semitones) detunes this one a little.
func next(now_s: float, jitter: float = 0.0) -> float:
	step = mini(_max_steps, step + 1) if now_s - _last_s <= _gap_s else 0
	_last_s = now_s
	return pitch(step, jitter)


## The pitch scale of ladder step `at`, detuned by `jitter` semitones.
func pitch(at: int, jitter: float = 0.0) -> float:
	return pow(2.0, (float(at) * _semitones + jitter) / 12.0)
