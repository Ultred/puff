extends GutTest
## The pearl chime climbs with a streak and starts over after a pause (data/cues.json "ladders").

const TuningScript := preload("res://autoload/tuning.gd")


func _ladder() -> StreakLadder:
	var cfg: Dictionary = TuningScript.load_all().table("cues.ladders.pearl_chime")
	return StreakLadder.new(float(cfg["gap_s"]), float(cfg["step_semitones"]), int(cfg["max_steps"]))


func test_each_pearl_in_a_streak_is_higher() -> void:
	var ladder: StreakLadder = _ladder()
	var last: float = 0.0
	for i: int in 5:
		var pitch: float = ladder.next(10.0 + 0.2 * i)
		assert_gt(pitch, last, "pearl %d was not higher than the one before" % i)
		last = pitch
	assert_eq(ladder.step, 4)


func test_a_gap_starts_the_ladder_again() -> void:
	var ladder: StreakLadder = _ladder()
	ladder.next(1.0)
	ladder.next(1.3)
	var gap: float = float(TuningScript.load_all().num("cues.ladders.pearl_chime.gap_s"))
	assert_eq(ladder.next(1.3 + gap * 0.99), 2.0 * 0.0 + ladder.pitch(2), "a pause shorter than the gap keeps climbing")
	assert_eq(ladder.next(1.3 + gap * 0.99 + gap + 0.01), 1.0, "after the gap it is back at the bottom note")
	assert_eq(ladder.step, 0)


func test_the_ladder_stops_at_its_top_and_jitter_only_detunes() -> void:
	var ladder: StreakLadder = _ladder()
	var top: float = 0.0
	for i: int in 40:
		top = ladder.next(float(i) * 0.1)
	assert_eq(top, ladder.pitch(int(TuningScript.load_all().num("cues.ladders.pearl_chime.max_steps"))), "the top is capped")
	assert_gt(ladder.pitch(3, 0.3), ladder.pitch(3), "positive jitter detunes upward")
	assert_lt(ladder.pitch(3, 0.3), ladder.pitch(4), "a detune never jumps a whole step")
