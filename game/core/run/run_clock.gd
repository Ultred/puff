class_name RunClock
extends RefCounted
## Turns frame time into whole fixed steps, so 60, 90 and 120 Hz screens step the same run.

# Frame times that are a hair under one step (vsync jitter) still count as one step.
const TOLERANCE_S := 1.0e-6

var step_s: float

var _max_steps: int
var _carry: float = 0.0


func _init(tuning: TuningData) -> void:
	step_s = 1.0 / tuning.num("run.step_hz")
	_max_steps = tuning.whole("run.max_steps_per_frame")


## How many fixed steps this frame owes.
func advance(delta: float) -> int:
	_carry += maxf(0.0, delta)
	var steps: int = floori((_carry + TOLERANCE_S) / step_s)
	if steps > _max_steps:
		# After a stall the lost time is dropped: catching it all up would make the next frame slower still.
		_carry = 0.0
		return _max_steps
	_carry = maxf(0.0, _carry - steps * step_s)
	return steps


## How far the time left over is into the next step, 0 .. 1, for drawing between steps.
func blend() -> float:
	return minf(1.0, _carry / step_s)


func reset() -> void:
	_carry = 0.0
