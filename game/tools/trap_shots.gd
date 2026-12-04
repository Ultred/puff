extends SceneTree
## Probe: the Chef's trap staged ahead of Puff while it closes (a film of crops around the trap in
## build/hazard_anim/trap_frames/), a foot still, and a second trap smashed by Mega (smash_frames/). "plain" hides the
## sand mound, for the before still. Windowed, e.g.
## timeout 300 godot --path game --resolution 960x540 --fixed-fps 60 -s res://tools/trap_shots.gd -- after

const OUT := "../build/hazard_anim/"
const CLOSE_FRAMES := 150
const SMASH_AT := 260
const SMASH_FRAMES := 150
const CROP := Vector2i(300, 420)

var _run: Node
var _frame: int = 0
var _tag: String = "after"
var _plain: bool = false
var _mega: bool = false


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		_tag = args[0]
	_plain = args.has("plain")


func _process(_delta: float) -> bool:
	if _run == null:
		_run = ShotUtil.start_run(root)
		return false
	_frame += 1
	ShotUtil.hold(_run, true, 120.0 if _mega else 280.0)
	if _frame == 2:
		_stage(420)
	if _plain:
		for hazard: Hazard in _run.get("_world").get("field").get("hazards"):
			var view: Node = _view_of(hazard)
			if view != null and view.get("_mound") != null:
				view.get("_mound").visible = false
	if _frame > 2 and _frame <= CLOSE_FRAMES and _frame % 2 == 0:
		_follow("trap_frames/%s_%03d" % [_tag, _frame / 2])
	if _frame == 60:
		ShotUtil.shot(root, OUT, "trap_foot_" + _tag)
	if _frame == SMASH_AT:
		_run.get("_world").get("field").set("hazards", [] as Array[Hazard])
		_stage(300)
		_mega = true
	if _mega:
		var mega: Variant = _run.get("_world").get("model").get("mega")
		if not mega.call("is_active"):
			mega.call("start")
	if _frame > SMASH_AT + 10 and _frame <= SMASH_AT + SMASH_FRAMES and _frame % 2 == 0:
		_follow("smash_frames/%s_%03d" % [_tag, (_frame - SMASH_AT) / 2])
	if _frame > SMASH_AT + SMASH_FRAMES:
		quit()
	return false


func _stage(dx: float) -> void:
	ShotUtil.hazard(_run, &"clam", dx, {"cy": 280.0})


func _view_of(hazard: Hazard) -> Node:
	for view: Node in _run.get_node("Hazards").get_children():
		if view.get("item") == hazard:
			return view
	return null


## Saves the screen cropped around the trap's view (its sand and the column), so a film follows it across the screen.
func _follow(name: String) -> void:
	var hazards: Array = _run.get("_world").get("field").get("hazards")
	if hazards.is_empty():
		return
	var view: Node = _view_of(hazards[0])
	if view == null:
		return
	await RenderingServer.frame_post_draw
	var image: Image = root.get_viewport().get_texture().get_image()
	var at: int = clampi(int((view as Node2D).position.x) - CROP.x / 2, 0, image.get_width() - CROP.x)
	var target: String = ProjectSettings.globalize_path("res://").path_join(OUT + name + ".png").simplify_path()
	DirAccess.make_dir_recursive_absolute(target.get_base_dir())
	image.get_region(Rect2i(at, 540 - CROP.y, CROP.x, CROP.y)).save_png(target)
