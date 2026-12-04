extends SceneTree
## Saves PNGs of Puff's rig in each state to build/rig/: one per state at 3x (one texel per pixel, as on a 1620p
## phone) and a sheet of all of them at game scale. Needs a window, so run it without --headless:
## godot --path game -s res://tools/rig_shots.gd

const RIG := preload("res://scenes/actors/puff/puff_rig.tscn")
const TuningScript := preload("res://autoload/tuning.gd")
const OUT := "../build/rig"
const STEP := 1.0 / 60.0
const SHOT := Vector2i(720, 600)
const WATER := Color(0.1, 0.38, 0.5)
const STATES: Array[String] = [
	"small", "swim_up", "half", "full", "gulp", "boost", "bonk", "mega", "fever", "faint",
]
# The event each state reacts to before its picture, if any.
const EVENTS: Dictionary = {"gulp": &"gulp", "boost": &"boost", "bonk": &"bonk", "faint": &"faint"}

var _data: TuningData = TuningScript.load_all()
var _out: String = ProjectSettings.globalize_path("res://").path_join(OUT).simplify_path()


func _initialize() -> void:
	process_frame.connect(_run, CONNECT_ONE_SHOT)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	var sheet: Array[SubViewport] = []
	for state: String in STATES:
		var zoom: float = 1.4 if state == "mega" else 3.0
		_save(await _shoot(state, zoom, SHOT), state)
		sheet.append(_view(state, 1.0, Vector2i(200, 180)))
	var row := Image.create_empty(200 * sheet.size(), 180, false, Image.FORMAT_RGBA8)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	for i: int in sheet.size():
		var image: Image = sheet[i].get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		row.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i(200 * i, 0))
	_save(row, "sheet_1x")
	print("rig shots saved to %s" % _out)
	quit(0)


func _shoot(state: String, zoom: float, size: Vector2i) -> Image:
	var view: SubViewport = _view(state, zoom, size)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return view.get_texture().get_image()


# A viewport with water behind the rig, posed in `state` by playing frames of the rig on a set-up model.
func _view(state: String, zoom: float, size: Vector2i) -> SubViewport:
	var view := SubViewport.new()
	view.size = size
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var water := ColorRect.new()
	water.color = WATER
	water.size = size
	view.add_child(water)
	var holder := Node2D.new()
	holder.position = Vector2(size) * 0.5
	holder.scale = Vector2.ONE * zoom
	view.add_child(holder)
	var rig: PuffRig = RIG.instantiate()
	holder.add_child(rig)
	var model := PuffModel.new(_data, false)
	var frames: int = _pose(model, state)
	rig.start(model)
	if EVENTS.has(state):
		rig.react({Events.KEY_NAME: EVENTS[state], &"jet": 1.2})
	for _i: int in frames:
		rig.show_puff(model, state == "swim_up", STEP)
	return view


# Sets the model's values for a state; returns how many frames to play before the picture.
func _pose(model: PuffModel, state: String) -> int:
	var amount: Dictionary = {"small": 0.0, "swim_up": 0.0, "half": 0.5, "fever": 0.3, "gulp": 0.2, "boost": 0.4}
	model.size.amount = amount.get(state, 1.0)
	model.size.radius = model.size.size_radius()
	match state:
		"mega":
			model.start_mega()
			model.size.radius = _data.num("puff.size.radius_max") + _data.num("puff.size.mega_radius_extra")
		"fever":
			model.flow.level = _data.whole("puff.flow.fever_level")
			model.flow.fever = _data.num("puff.flow.fever_s")
		"swim_up":
			model.swim.vy = -_data.num("puff.swim.max_rise")
		"gulp", "boost":
			return 16
		"bonk":
			return 9
		"faint":
			return 90
	return 60


func _save(image: Image, name: String) -> void:
	image.save_png(_out.path_join(name + ".png"))
