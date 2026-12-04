extends SceneTree
## Probe: plays the run with the Chef's trap, the nets, jellyfish and a moray staged ahead of Puff (held at one
## height so he meets them) and saves screenshots to build/hazard_anim/<tag>_*.png, plus every frame of the trap
## closing and snapping as <tag>_trap_gif_NNN.png. Windowed, e.g.
## timeout 300 godot --path game --resolution 960x540 --fixed-fps 60 -s res://tools/hazard_anim_shots.gd -- after

const OUT := "../build/hazard_anim/"

var _run: Node
var _frame: int = 0
var _plan: Array = []
var _tag: String = "after"
var _film_until: int = -1
var _film_n: int = 0
var _hold_y: float = 280.0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		_tag = args[0]
	_plan = [
		[2, _stage_trap], [20, _shot.bind("trap_open")], [24, _film.bind(110)],
		[60, _shot.bind("trap_closing")], [100, _shot.bind("trap_shut")],
		[140, _stage_bands], [150, _shot.bind("bands_rest")],
		[240, _stage_jelly], [250, _shot.bind("jelly_a")], [254, _shot.bind("jelly_b")],
		[292, _shot.bind("jelly_touch")], [297, _shot.bind("jelly_squash")], [304, _shot.bind("jelly_back")],
		[330, _stage_moray], [350, _shot.bind("moray_a")], [362, _shot.bind("moray_b")],
		[374, _shot.bind("moray_c")], [400, _quit],
	]
	# Each net is shot as Puff meets it and just after (the bulge springing back).
	for i: int in 3:
		_plan.insert(7 + i * 2, [171 + i * 20, _shot.bind("net_%d_touch" % i)])
		_plan.insert(8 + i * 2, [177 + i * 20, _shot.bind("net_%d_spring" % i)])
	_plan.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))


func _process(_delta: float) -> bool:
	if _run == null:
		_run = ShotUtil.start_run(root)
		return false
	_frame += 1
	ShotUtil.hold(_run, true)
	_run.get("_world").get("model").get("swim").set("y", _hold_y)
	if _frame <= _film_until:
		_shot("trap_gif_%03d" % _film_n)
		_film_n += 1
	while not _plan.is_empty() and int(_plan[0][0]) <= _frame:
		(_plan.pop_front()[1] as Callable).call()
	return false


func _clear() -> void:
	var world: Variant = _run.get("_world")
	world.get("field").set("hazards", [] as Array[Hazard])
	(world.get("pickups").get("pickups") as Array).clear()


func _stage_trap() -> void:
	_clear()
	_hold_y = 280.0
	ShotUtil.hazard(_run, &"clam", 420, {"cy": 280.0})
	_run.get("_world").get("pickups").spawn({"kind": "clam_pearl", "x": ShotUtil.ahead(_run, 420), "y": 280.0})


func _stage_bands() -> void:
	_clear()
	_hold_y = 300.0
	ShotUtil.hazard(_run, &"net", 150, {"variant": "full"})
	ShotUtil.hazard(_run, &"net", 420, {"variant": "top"})
	ShotUtil.hazard(_run, &"net", 690, {"variant": "bot"})


func _stage_jelly() -> void:
	_clear()
	_hold_y = 300.0
	ShotUtil.hazard(_run, &"jelly", 300, {"y": 200.0})
	ShotUtil.hazard(_run, &"jelly", 560, {"y": 120.0})


func _stage_moray() -> void:
	_clear()
	_hold_y = 300.0
	ShotUtil.hazard(_run, &"moray", 420, {})


func _film(frames: int) -> void:
	_film_until = _frame + frames


func _shot(name: String) -> void:
	ShotUtil.shot(root, OUT, _tag + "_" + name)


func _quit() -> void:
	quit()
