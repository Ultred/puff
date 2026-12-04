extends GutTest
## The fixed clock steps the run the same on 60, 90 and 120 Hz screens and never spirals after a stall.

const Kit := preload("res://tests/core/puff/puff_kit.gd")


func _steps_over(clock: RunClock, frame_hz: float, frames: int) -> int:
	var total: int = 0
	for _i: int in frames:
		total += clock.advance(1.0 / frame_hz)
	return total


func test_one_second_is_the_same_number_of_steps_at_any_refresh_rate() -> void:
	var hz: int = Kit.tuning().whole("run.step_hz")
	for frame_hz: int in [60, 90, 120, 144]:
		var steps: int = _steps_over(RunClock.new(Kit.tuning()), frame_hz, frame_hz)
		assert_almost_eq(steps, hz, 1, "%d Hz screen" % frame_hz)


func test_a_60_hz_screen_steps_once_every_frame() -> void:
	var clock := RunClock.new(Kit.tuning())
	for _i: int in 240:
		assert_eq(clock.advance(clock.step_s), 1)


func test_a_stall_is_capped_and_the_lost_time_is_dropped() -> void:
	var clock := RunClock.new(Kit.tuning())
	var cap: int = Kit.tuning().whole("run.max_steps_per_frame")
	assert_eq(clock.advance(2.0), cap, "a 2 s hitch steps only the cap")
	assert_eq(clock.advance(clock.step_s), 1, "the next normal frame is back to one step")


func test_blend_is_how_far_into_the_next_step_the_frame_is() -> void:
	var clock := RunClock.new(Kit.tuning())
	assert_eq(clock.advance(clock.step_s * 0.25), 0)
	assert_almost_eq(clock.blend(), 0.25, 0.001)
	assert_eq(clock.advance(clock.step_s * 0.75), 1)
	assert_almost_eq(clock.blend(), 0.0, 0.001)


func test_reset_forgets_the_time_carried_over() -> void:
	var clock := RunClock.new(Kit.tuning())
	clock.advance(clock.step_s * 0.9)
	clock.reset()
	assert_eq(clock.advance(clock.step_s * 0.5), 0)
