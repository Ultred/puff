extends SceneTree
## Probe: the HUD over a plain water colour, driven through idle, a hit, a gulp, a boost, low O2 and a full Mega bar,
## saving the top-left corner every few frames to build/ui/o2_life_frames/ (assemble the GIF with PIL) and stills of
## the idle bar. With "flow" instead drives FLOW through gains, FEVER and losses into build/ui/flow_frames/. Windowed:
## timeout 300 godot --path game --resolution 960x540 --fixed-fps 60 -s res://tools/o2_life_shots.gd [-- flow]

const OUT := "../build/ui/o2_life_frames/"
const FLOW_OUT := "../build/ui/flow_frames/"
const FLOW_BEATS: Dictionary = {
	0: {"flow": 0}, 30: {"flow": 1}, 55: {"flow": 2}, 80: {"flow": 3}, 105: {"flow": 4}, 130: {"flow": 5},
	260: {"fever": true}, 380: {"fever": false}, 420: {"flow": 3}, 500: {"flow": 0}, 600: {},
}
const EVERY := 3
## frame -> {o2, mega, boost, word}: the state from that frame on (o2 and mega are 0..1).
const BEATS: Dictionary = {
	0: {"o2": 0.85, "mega": 0.3, "boost": 0.0},
	40: {"mega": 0.55},
	90: {"o2": 0.55},
	230: {"o2": 0.88},
	320: {"boost": 1.0},
	400: {"boost": 0.0},
	420: {"o2": 0.22},
	520: {"o2": 0.7, "mega": 0.97},
	600: {"mega": 1.0},
	700: {},
}

var _flow: bool = false
var _hud: Node
var _frame: int = 0
var _state: Dictionary = {"score": 12340, "distance": 846, "pearls": 12, "flow": 2, "fever": false}


func _initialize() -> void:
	_flow = OS.get_cmdline_user_args().has("flow")


func _process(_delta: float) -> bool:
	if _hud == null:
		var water := ColorRect.new()
		water.color = Color("2c6f7d")
		water.size = Vector2(960, 540)
		root.add_child(water)
		_hud = (load("res://ui/hud/hud.tscn") as PackedScene).instantiate()
		root.add_child(_hud)
		return false
	var beats: Dictionary = FLOW_BEATS if _flow else BEATS
	if beats.has(_frame):
		_state.merge(beats[_frame], true)
		if _flow and _frame == 260:
			_hud.call("pop_status", "fever", Vector2(230, 270), 30.0)
		if not _flow and (_frame == 90 or _frame == 420):
			_hud.call("pop_status", "bonk", Vector2(230, 270), 30.0)
	_hud.call("show_state", _state)
	if _frame % EVERY == 0:
		ShotUtil.shot(root, FLOW_OUT if _flow else OUT, "f%03d" % (_frame / EVERY))
	if _frame == 30:
		ShotUtil.shot(root, "../build/ui/", "o2_life_idle")
	_frame += 1
	if _frame > int(beats.keys()[-1]):
		quit()
	return false
