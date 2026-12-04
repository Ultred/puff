extends SceneTree
## Probe: plays the run with O2 held low (no hazards, no faint) so the low-O2 signal shows, and saves a still as
## build/feel/low_o2_<tag>.png and every other frame of 4 s as build/feel/frames/low_o2_<tag>/NNN.png. Windowed:
## timeout 300 godot --path game --resolution 960x540 --fixed-fps 60 -s res://tools/low_o2_shots.gd -- after

const OUT := "../build/feel/"
const FRAMES := 240
const STILL := 150
const O2_SHARE := 0.15

var _run: Node
var _frame: int = 0
var _tag: String = "after"


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		_tag = args[0]


func _process(_delta: float) -> bool:
	if _run == null:
		_run = ShotUtil.start_run(root)
		return false
	_frame += 1
	var world: Variant = _run.get("_world")
	world.get("generator").set("next_x", 1.0e9)
	var model: Variant = world.get("model")
	model.get("warm_up").set("enabled", false)
	var oxygen: Variant = model.get("oxygen")
	oxygen.set("level", float(oxygen.get("capacity")) * O2_SHARE)
	# Gentle swim taps keep Puff mid-water.
	_run.get("_input").set("swim", float(model.get("swim").get("y")) > 280.0)
	if _frame > 30 and _frame % 2 == 0 and _frame <= 30 + FRAMES:
		ShotUtil.shot(root, OUT, "frames/low_o2_%s/%03d" % [_tag, (_frame - 30) / 2])
	if _frame == 30 + STILL:
		ShotUtil.shot(root, OUT, "low_o2_" + _tag)
	return _frame > 40 + FRAMES
