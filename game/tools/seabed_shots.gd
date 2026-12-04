extends SceneTree
## Probe: the seabed as the run shows it (build/world/seabed_<tag>.png), a moray staged ahead of Puff
## (moray_<tag>.png), and with a second tag argument "gif" a frame every few frames of the seabed moving (build/world/
## gif_frames/). Windowed, e.g.
## timeout 300 godot --path game --resolution 960x540 --fixed-fps 60 -s res://tools/seabed_shots.gd -- after gif

const OUT := "../build/world/"
const SEABED_AT := 300
const GIF_FROM := 360
const GIF_FRAMES := 72
const GIF_EVERY := 3
const MORAY_AT := 700
const MORAY_SHOTS: Array[int] = [725, 740]

var _run: Node
var _frame: int = 0
var _tag: String = "after"
var _gif: bool = false


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		_tag = args[0]
	_gif = args.size() > 1 and args[1] == "gif"


func _process(_delta: float) -> bool:
	if _run == null:
		_run = ShotUtil.start_run(root)
		return false
	_frame += 1
	ShotUtil.hold(_run, true, 280.0)
	if _frame == SEABED_AT:
		ShotUtil.shot(root, OUT, "seabed_" + _tag)
	if _gif and _frame >= GIF_FROM and _frame < GIF_FROM + GIF_FRAMES * GIF_EVERY and _frame % GIF_EVERY == 0:
		ShotUtil.shot(root, OUT, "gif_frames/f%03d" % ((_frame - GIF_FROM) / GIF_EVERY))
	if _frame == MORAY_AT:
		var world: Variant = _run.get("_world")
		world.get("field").set("hazards", [] as Array[Hazard])
		ShotUtil.hazard(_run, &"moray", 420, {})
	if MORAY_SHOTS.has(_frame):
		ShotUtil.shot(root, OUT, "moray_%s_%d" % [_tag, MORAY_SHOTS.find(_frame)])
	if _frame > MORAY_SHOTS[-1] + 5:
		quit()
	return false
