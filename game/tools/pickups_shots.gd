extends ShotRun
## Probe: a pearl row and an air bubble row idling above and below Puff's lane, then Puff swimming through a pearl
## row and a bubble set (magnet, pops, pearls flying to the counter, the air gauge pulsing); every third frame goes to
## build/feel/pickups_frames/NNN.png and a still at game size to build/feel/pickups_<tag>.png. Windowed:
## timeout 300 godot --path game --resolution 960x540 --fixed-fps 60 -s res://tools/pickups_shots.gd -- after

const LANE_Y := 280.0
const FROM := 6
const FRAMES := 170
const EVERY := 3
const STILL_AT := 120
const PUFF_FROM := 150


func _setup() -> void:
	out = "../build/feel/"


func _step() -> void:
	ShotUtil.hold(run, false, LANE_Y)
	var world: Variant = run.call("world")
	if frame == 2:
		_row(world, "pearl", 150.0, 190.0, 9)
		_row(world, "pearl", LANE_Y, 330.0, 9)
		world.get("stream").call("add_set", {"x": ShotUtil.ahead(run, 220.0), "y": 410.0, "formation": "line"})
		world.get("stream").call("add_set", {"x": ShotUtil.ahead(run, 760.0), "y": LANE_Y, "formation": "line"})
	run.get_node("ThumbInput").set("puff", frame >= PUFF_FROM)
	film(FROM, FRAMES, EVERY, "pickups_frames/%03d")
	still(STILL_AT, "pickups_" + tag)
	if frame > FROM + FRAMES * EVERY:
		quit()


func _row(world: Variant, kind: String, y: float, dx: float, count: int) -> void:
	for i: int in count:
		world.get("pickups").call("spawn", {"kind": kind, "x": ShotUtil.ahead(run, dx + 34.0 * i), "y": y})
