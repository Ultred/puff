extends GutTest
## The run's counters for the game-over card and the records.

const Kit := preload("res://tests/core/puff/puff_kit.gd")


func test_counters_add_up_by_id() -> void:
	var stats := RunStats.new()
	stats.add(RunStats.BONKS)
	stats.add(RunStats.BONKS)
	stats.add(RunStats.DODGES)
	stats.add(RunStats.ESCAPES, 3)
	assert_eq(stats.count(RunStats.BONKS), 2)
	assert_eq(stats.count(RunStats.DODGES), 1)
	assert_eq(stats.count(RunStats.ESCAPES), 3)
	assert_eq(stats.count(RunStats.PEARLS), 0)


func test_every_mega_start_counts_whatever_started_it() -> void:
	var puff: PuffModel = Kit.model()
	var stats := RunStats.new()
	puff.start_mega()
	Kit.run(puff, false, false, 6.0)
	puff.start_mega()
	stats.read_events(puff.drain_events())
	assert_eq(stats.count(RunStats.MEGAS), 2)
	stats.read_events(puff.drain_events())
	assert_eq(stats.count(RunStats.MEGAS), 2, "drained events are not counted twice")


func test_distance_is_whole_metres_swum() -> void:
	var puff: PuffModel = Kit.model()
	var stats := RunStats.new()
	puff.distance = Kit.num("score.px_per_metre") * 12.5
	stats.track(puff, Score.new(Kit.tuning()))
	assert_eq(stats.distance_m, 12)
	assert_eq(stats.to_dict()[&"distance_m"], 12)
