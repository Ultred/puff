extends SceneTree
## Films 3 s of Puff idling on every base pose that has a bend entry (data/bend.json "poses"): breath, bob, tail
## swish, fin flutter, body wave, the blink-like pulse and the drifts, each pose on its own seeded drive. Saves every
## 3rd frame (20 fps) to build/feel/idle_<pose>_NN.png and all poses side by side as idle_all_NN.png, and prints the
## biggest per-frame vertex step (BendMirror) in game px. Needs a window:
## godot --path game --fixed-fps 60 -s res://tools/idle_shots.gd

const TuningScript := preload("res://autoload/tuning.gd")
const OUT := "../build/feel"
const STEP := 1.0 / 60.0
const PRE_ROLL := 30
const FRAMES := 180
const EVERY := 3
const PANEL := Vector2i(380, 360)
const BALL_PX := 72.0
const WATER := Color(0.1, 0.38, 0.5)

var _data: TuningData = TuningScript.load_all()
var _out: String = ProjectSettings.globalize_path("res://").path_join(OUT).simplify_path()
var _views: Array[SubViewport] = []
var _bends: Array[Bend] = []
var _holders: Array[Node2D] = []
var _values: Array[BendDrive.Values] = []
var _names: Array[String] = []
var _worst := PackedFloat32Array()


func _initialize() -> void:
	process_frame.connect(_run, CONNECT_ONE_SHOT)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	var radius_min: float = _data.num("puff.size.radius_min")
	var radius_max: float = _data.num("puff.size.radius_max")
	for key: String in (_data.table("bend")["poses"] as Dictionary).keys():
		var pose: String = key.get_slice("/", 1)
		var bend: Bend = Bend.for_pose(_data, key.get_slice("/", 0), pose)
		var shown_r: float = float(BendWeights.pose_entry("puff", pose).get("model_radius", radius_min))
		bend.drive.reset(_names.size())
		var values := BendDrive.Values.new()
		values.size = clampf((shown_r - radius_min) / (radius_max - radius_min), 0.0, 1.0)
		_stage(bend, shown_r)
		_values.append(values)
		_names.append(pose)
		_worst.append(0.0)
	var last: Array[PackedVector2Array] = []
	last.resize(_bends.size())
	for f: int in PRE_ROLL + FRAMES:
		for i: int in _bends.size():
			_bends[i].bend(_values[i], STEP)
			_holders[i].position = _bends[i].drive.bob
			_holders[i].scale = Vector2.ONE * _bends[i].drive.lungs
			var now: PackedVector2Array = _placed(i)
			if not last[i].is_empty():
				_worst[i] = maxf(_worst[i], _step_px(last[i], now))
			last[i] = now
		await RenderingServer.frame_post_draw
		if f >= PRE_ROLL and (f - PRE_ROLL) % EVERY == 0:
			_save(int((f - PRE_ROLL) / float(EVERY)))
	for i: int in _names.size():
		print("idle %s: biggest vertex step %.3f game px a frame" % [_names[i], _worst[i]])
	quit(0)


# A water panel with the pose fitted to its game radius, shown at BALL_PX on screen.
func _stage(bend: Bend, shown_r: float) -> void:
	var view := SubViewport.new()
	view.size = PANEL
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var water := ColorRect.new()
	water.color = WATER
	water.size = PANEL
	view.add_child(water)
	var stage := Node2D.new()
	stage.position = Vector2(PANEL) * 0.5
	stage.scale = Vector2.ONE * BALL_PX / shown_r
	view.add_child(stage)
	var holder := Node2D.new()
	stage.add_child(holder)
	bend.scale = Vector2.ONE * shown_r / bend.radius
	bend.rotation = -bend.heading
	holder.add_child(bend)
	_views.append(view)
	_bends.append(bend)
	_holders.append(holder)


# Where the sampled vertices are drawn, in game px (the stage's parent space divided by its zoom).
func _placed(i: int) -> PackedVector2Array:
	var bend: Bend = _bends[i]
	var to_game: Transform2D = _holders[i].transform * bend.transform
	var out := PackedVector2Array()
	for p: Vector2 in BendMirror.points(bend, 4):
		out.append(to_game * p)
	return out


static func _step_px(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var most: float = 0.0
	for k: int in a.size():
		most = maxf(most, a[k].distance_to(b[k]))
	return most


func _save(n: int) -> void:
	var row := Image.create_empty(PANEL.x * _views.size(), PANEL.y, false, Image.FORMAT_RGB8)
	for i: int in _views.size():
		var image: Image = _views[i].get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		image.save_png(_out.path_join("idle_%s_%02d.png" % [_names[i], n]))
		row.blit_rect(image, Rect2i(Vector2i.ZERO, PANEL), Vector2i(PANEL.x * i, 0))
	row.save_png(_out.path_join("idle_all_%02d.png" % n))
