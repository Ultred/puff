class_name SpeedFeel
extends RefCounted
## The run's speed feel as one smoothed value 0..1 (FEVER on, Mega dash, boosting near top speed; data/speed_feel.json)
## that scales every speed cue, plus the short shake pulse. The shake follows the Settings "screen shake" option.

## 0 = calm, 1 = the fastest the run feels.
var value: float = 0.0

var _feel: Dictionary
var _shake: Dictionary
var _shake_t: float = 1.0e9


func _init(data: TuningData) -> void:
	_feel = data.table("speed_feel.feel")
	_shake = data.table("speed_feel.shake")


## One frame: what the run is doing now (boost_share 0..1 as the world reads it).
func advance(fever: bool, mega: bool, boost_share: float, dt: float) -> void:
	var want: float = 0.0
	if fever:
		want = float(_feel["fever"])
	if mega:
		want = maxf(want, float(_feel["mega"]))
	want = maxf(want, float(_feel["boost"]) * smoothstep(float(_feel["boost_from"]), 1.0, boost_share))
	var rate: float = float(_feel["rise_per_s"]) if want > value else float(_feel["fall_per_s"])
	value = move_toward(value, want, rate * dt)
	_shake_t += dt


func reset() -> void:
	value = 0.0
	_shake_t = 1.0e9


## A shake pulse (FEVER or Mega start, a Mega smash); nothing when the player turned screen shake off.
func pulse() -> void:
	if Services.screen_shake:
		_shake_t = 0.0


## Where the play layer sits this frame: a few px and gone within shake_s.
func shake_offset() -> Vector2:
	var length: float = float(_shake["s"])
	if _shake_t >= length:
		return Vector2.ZERO
	var k: float = 1.0 - _shake_t / length
	var phase: float = TAU * _shake_t * float(_shake["hz"])
	return Vector2(sin(phase), 0.7 * cos(phase * 1.31)) * float(_shake["px"]) * k * k
