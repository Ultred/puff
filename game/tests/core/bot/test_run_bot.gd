extends GutTest
## The run bot the simulator relies on: a seed plays the same run every time, and it gets through the scripted
## opening without the warm-up's safety net most of the time, so the sim's numbers say something.

const PuffKit := preload("res://tests/core/puff/puff_kit.gd")
const OPENING_SEEDS := 20


func test_the_same_seed_plays_the_same_run() -> void:
	var first: Dictionary = BotRun.play(PuffKit.tuning(), 11, 90.0)
	var again: Dictionary = BotRun.play(PuffKit.tuning(), 11, 90.0)
	assert_eq(again, first)
	assert_gt(float(first["seconds"]), 10.0, "a run long enough to have met the opening's hazards")


func test_the_bot_gets_through_the_opening_most_of_the_time() -> void:
	# The opening ends with this hazard, and nothing random comes before it.
	var last: StringName = StringName(PuffKit.tuning().list("opening.script").back()["pattern"])
	var through: int = 0
	for seed_value: int in OPENING_SEEDS:
		var played := BotRun.new(PuffKit.tuning(), 100 + seed_value, false)
		while not played.run.is_over() and _beaten(played.step()) != last:
			pass
		if not played.run.is_over():
			through += 1
	gut.p("through the opening without warm-up: %d of %d" % [through, OPENING_SEEDS])
	assert_gt(through, OPENING_SEEDS / 2)


func _beaten(events: Array[Dictionary]) -> StringName:
	for event: Dictionary in events:
		if event[Events.KEY_NAME] == Events.HAZARD_BEATEN:
			return StringName(event[Hazard.KEY_HAZARD])
	return &""
