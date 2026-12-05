extends SceneTree
## Films the run through normal, FEVER and a Mega dash for the speed-feel GIF, and saves a still at the top of the Mega
## dash (build/feel/speed_feel/frame_NNN.png every 3rd frame, still_top.png). Puff holds mid-lane under a shield
## with a few hazards placed ahead. Needs a window, run in the foreground:
## timeout 300 godot --path game --resolution 960x540 --fixed-fps 60 -s res://tools/speed_feel_shots.gd

const OUT := "../build/feel/speed_feel/"
const FEVER_AT := 120
const MEGA_AT := 300
const END_AT := 500
const STILL_AT := 440
const EVERY := 3
## Frame -> [kind, dx, args] for hazards placed ahead of Puff.
const HAZARDS: Dictionary = {
	40: [&"clam", 700, {"cy": 420.0}], 150: [&"shark", 760, {"y": 110.0}], 250: [&"jelly", 700, {"y": 450.0}],
	330: [&"shark", 760, {"y": 110.0}], 400: [&"clam", 700, {"cy": 420.0}],
}

var _run: Node
var _frame: int = 0
var _started: bool = false


func _process(_delta: float) -> bool:
	if _run == null:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://").path_join(OUT).simplify_path())
		_run = ShotUtil.start_run(root)
		return false
	if not _started:
		_started = true
		_play()
	return false


func _play() -> void:
	var model: PuffModel = _run.call(&"world").get(&"model")
	while _frame < END_AT:
		await process_frame
		_frame += 1
		var state: Object = _run.call(&"world")
		ShotUtil.hold(_run, true, 270.0 + 50.0 * sin(float(_frame) / 40.0))
		if HAZARDS.has(_frame):
			var h: Array = HAZARDS[_frame]
			ShotUtil.hazard(_run, h[0], h[1], h[2])
		if _frame == FEVER_AT:
			state.get(&"model").get(&"flow").set(&"level", 4)
			state.get(&"model").get(&"flow").call(&"add")
		if _frame == MEGA_AT:
			model.start_mega()
		if _frame > FEVER_AT and _frame < MEGA_AT:
			state.get(&"model").get(&"flow").set(&"fever", 6.0)
		if _frame > MEGA_AT:
			model.mega.meter = model.mega.full
		if _frame % EVERY == 0 or _frame == STILL_AT:
			await _save("frame_%03d" % _frame)
	print("saved to %s" % OUT)
	quit(0)


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var dir: String = ProjectSettings.globalize_path("res://").path_join(OUT).simplify_path()
	var image: Image = root.get_viewport().get_texture().get_image()
	image.save_png(dir.path_join(name + ".png"))
	if _frame == STILL_AT:
		image.save_png(dir.path_join("still_top.png"))
