extends SceneTree
## Films Puff's rig through three scripted moments for the feel GIFs: the puff-up (small to full, hold, boost), the
## face (idle blinks at each size, then FEVER) and the swim (taps at speed, a boost). Saves every 60 Hz frame of the
## puff-up (for a slow-motion GIF) and every other one of the rest as build/feel/frames/<tag>/<clip>_NNN.png, which
## the feel GIFs are put together from. Needs a window:
## godot --path game -s res://tools/rig_gifs.gd -- --tag new

const RIG := preload("res://scenes/actors/puff/puff_rig.tscn")
const TuningScript := preload("res://autoload/tuning.gd")
const OUT := "../build/feel/frames"
const STEP := 1.0 / 60.0
const EVERY: Dictionary = {"puffup": 1, "face": 2, "swim": 2}
const SIZE := Vector2i(420, 360)
const ZOOM := 2.2
const WATER := Color(0.1, 0.38, 0.5)
const CLIPS: Array[String] = ["puffup", "face", "swim"]

var _data: TuningData = TuningScript.load_all()
var _out: String


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var at: int = args.find("--tag")
	var tag: String = args[at + 1] if at >= 0 and at + 1 < args.size() else "new"
	_out = ProjectSettings.globalize_path("res://").path_join(OUT).path_join(tag).simplify_path()
	process_frame.connect(_run, CONNECT_ONE_SHOT)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	for clip: String in CLIPS:
		await _film(clip)
	print("rig frames saved to %s" % _out)
	quit(0)


func _film(clip: String) -> void:
	var view := SubViewport.new()
	view.size = SIZE
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var water := ColorRect.new()
	water.color = WATER
	water.size = SIZE
	view.add_child(water)
	var holder := Node2D.new()
	holder.scale = Vector2.ONE * ZOOM
	view.add_child(holder)
	var rig: PuffRig = RIG.instantiate()
	holder.add_child(rig)
	var model := PuffModel.new(_data, false)
	var start_y: float = model.swim.y
	rig.start(model)
	var frames: int = _length(clip)
	for i: int in frames:
		var input: Vector2i = _input(clip, i * STEP, model)
		model.step(input.x == 1, input.y == 1, STEP)
		_force(clip, i * STEP, model)
		model.oxygen.level = model.oxygen.capacity
		for event: Dictionary in model.drain_events():
			rig.react(event)
		rig.show_puff(model, input.x == 1, STEP)
		var rise: float = clampf((model.swim.y - start_y) * 0.35, -60.0, 60.0) if clip == "swim" else 0.0
		holder.position = Vector2(SIZE) * 0.5 + Vector2(0.0, rise)
		var every: int = EVERY[clip]
		if i % every == 0:
			await RenderingServer.frame_post_draw
			view.get_texture().get_image().save_png(_out.path_join("%s_%03d.png" % [clip, i / every]))
		else:
			await process_frame
	view.queue_free()


func _length(clip: String) -> int:
	return roundi({"puffup": 4.0, "face": 12.0, "swim": 5.0}[clip] / STEP)


# (swim, puff) held at time t.
func _input(clip: String, t: float, _model: PuffModel) -> Vector2i:
	match clip:
		"puffup":
			return Vector2i(0, 1 if t >= 0.5 and t < 2.0 else 0)
		"swim":
			if t < 3.2:
				return Vector2i(1 if fmod(t, 0.8) < 0.38 else 0, 0)
			return Vector2i(0, 1 if t >= 3.4 and t < 3.9 else 0)
	return Vector2i.ZERO


# The face clip holds each size still (small, half, full) and turns FEVER on for the last part.
func _force(clip: String, t: float, model: PuffModel) -> void:
	if clip == "swim":
		model.speed = maxf(model.speed, 420.0)
	if clip != "face":
		return
	model.size.amount = 0.0 if t < 4.0 else (0.5 if t < 7.0 else 1.0)
	model.size.radius = model.size.size_radius()
	if t >= 9.5 and not model.flow.is_fever():
		model.flow.level = _data.whole("puff.flow.fever_level")
		model.flow.fever = _data.num("puff.flow.fever_s")
