extends ShotRun
## Probe: the seabed as the run shows it (build/world/seabed_<tag>.png), a moray staged ahead of Puff
## (moray_<tag>.png), and with a second tag argument "gif" a frame every few frames of the seabed moving (build/world/
## gif_frames/). Windowed, e.g.
## timeout 300 godot --path game --resolution 960x540 --fixed-fps 60 -s res://tools/seabed_shots.gd -- after gif

const SEABED_AT := 300
const GIF_FROM := 360
const GIF_FRAMES := 72
const GIF_EVERY := 3
const MORAY_AT := 700
const MORAY_SHOTS: Array[int] = [725, 740]

var _gif: bool = false


func _setup() -> void:
	out = "../build/world/"
	_gif = args.size() > 1 and args[1] == "gif"


func _step() -> void:
	ShotUtil.hold(run, true, 280.0)
	still(SEABED_AT, "seabed_" + tag)
	if _gif:
		film(GIF_FROM, GIF_FRAMES, GIF_EVERY, "gif_frames/f%03d")
	if frame == MORAY_AT:
		run.call("world").get("field").set("hazards", [] as Array[Hazard])
		ShotUtil.hazard(run, &"moray", 420, {})
	if MORAY_SHOTS.has(frame):
		ShotUtil.shot(root, out, "moray_%s_%d" % [tag, MORAY_SHOTS.find(frame)])
	if frame > MORAY_SHOTS[-1] + 5:
		quit()
