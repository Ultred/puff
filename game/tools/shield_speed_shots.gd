extends SceneTree
## Films the shielded Puff from a calm swim through FEVER and a Mega dash to a sudden stop, for the shield's speed look
## (its rim and the spray off its front): build/feel/shield_speed_frames/frame_NNN.png every 2nd frame, plus
## still_fever.png and still_mega.png. Needs a window, run in the foreground:
## timeout 300 godot --path game --resolution 960x540 --fixed-fps 60 -s res://tools/shield_speed_shots.gd

const OUT := "../build/feel/shield_speed_frames/"
const FEVER_AT := 90
const MEGA_AT := 230
const STOP_AT := 400
const END_AT := 470
const STILLS: Dictionary = {200: "still_fever", 380: "still_mega"}
const EVERY := 2

var _run: Node
var _frame: int = 0
var _started: bool = false


func _process(_delta: float) -> bool:
	if _run == null:
		_run = ShotUtil.start_run(root)
		return false
	if not _started:
		_started = true
		_play()
	return false


func _play() -> void:
	# Untyped: a SceneTree script can't compile the run's classes that use autoloads.
	var model: Object = _run.call(&"world").get(&"model")
	var flow: Object = model.get(&"flow")
	var mega: Object = model.get(&"mega")
	while _frame < END_AT:
		await process_frame
		_frame += 1
		ShotUtil.hold(_run, true, 270.0 + 30.0 * sin(float(_frame) / 40.0))
		if _frame == FEVER_AT:
			flow.set(&"level", 4)
			flow.call(&"add")
		if _frame > FEVER_AT and _frame < MEGA_AT:
			flow.set(&"fever", 6.0)
		if _frame == MEGA_AT:
			model.call(&"start_mega")
		if _frame > MEGA_AT and _frame < STOP_AT:
			mega.set(&"meter", mega.get(&"full"))
		if _frame >= STOP_AT:
			# A sudden stop: Mega and FEVER over and the speed feel dropped at once.
			mega.set(&"meter", 0.0)
			flow.set(&"fever", 0.0)
			_run.get(&"_feel").set(&"value", 0.1)
		if _frame % EVERY == 0:
			await ShotUtil.shot(root, OUT, "frame_%03d" % _frame)
		if STILLS.has(_frame):
			await ShotUtil.shot(root, OUT, STILLS[_frame])
	print("saved to %s" % OUT)
	quit(0)
