extends ShotRun
## Probe: plays the run with O2 held low (no hazards, no faint) so the low-O2 signal shows, and saves a still as
## build/feel/low_o2_<tag>.png and every other frame of 4 s as build/feel/frames/low_o2_<tag>/NNN.png. Windowed:
## timeout 300 godot --path game --resolution 960x540 --fixed-fps 60 -s res://tools/low_o2_shots.gd -- after

const FRAMES := 240
const STILL := 150
const O2_SHARE := 0.15


func _step() -> void:
	var world: Variant = run.call("world")
	world.get("generator").set("next_x", 1.0e9)
	var model: Variant = world.get("model")
	model.get("warm_up").set("enabled", false)
	var oxygen: Variant = model.get("oxygen")
	oxygen.set("level", float(oxygen.get("capacity")) * O2_SHARE)
	# Gentle swim taps keep Puff mid-water.
	run.get_node("ThumbInput").set("swim", float(model.get("swim").get("y")) > 280.0)
	film(32, FRAMES / 2, 2, "frames/low_o2_%s/%%03d" % tag)
	still(30 + STILL, "low_o2_" + tag)
	if frame > 40 + FRAMES:
		quit()
