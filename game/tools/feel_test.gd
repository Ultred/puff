extends Control
## The one-day animation-feel test (docs/research/animation-feel.md, "The one-day test"): the same 1 s swim loop on
## puff/small, (a) today's rig (whole-pose swaps) beside (b) the pose bent on a mesh (scenes/fx/bend). Run the
## scene to watch it loop; `-- --shots` also measures and saves frames to build/feel/ (tools/feel_shots.gd) and
## quits, `--close` shows one texel per pixel, `--puff` adds a short puff press to the loop:
## godot --path game --fixed-fps 60 --resolution 780x400 res://tools/feel_test.tscn -- --shots

const RIG := preload("res://scenes/actors/puff/puff_rig.tscn")
const TuningScript := preload("res://autoload/tuning.gd")
const SHOTS := preload("res://tools/feel_shots.gd")
const STEP := 1.0 / 60.0
const LOOP := 60
const HOLD := 27
const PUFF_FROM := 30
const PUFF_TO := 42
const WATER := Color(0.1, 0.38, 0.5)
const NAMES: Array[String] = ["a  today: pose swaps", "b  bend: one pose on a mesh"]

var model: PuffModel
var rig: PuffRig
var motion: PuffMotion
var bend: Bend
var frame: int = 0
var loop_frames: int = LOOP
var water: Color = WATER
var views: Array[SubViewport] = []
## Microseconds each side's update took on the last frame (a, b).
var cost_us := PackedInt64Array([0, 0])
var zoom: float = 3.0
var panel := Vector2i(360, 320)
var prefix: String = ""
## True while tools/feel_shots.gd steps the loop itself.
var driven: bool = false

var _data: TuningData = TuningScript.load_all()
var _cfg: Dictionary = _data.table("puff_rig")
var _holder := Node2D.new()
var _values := BendDrive.Values.new()
var _rise_top: float = _data.num("puff.swim.max_rise")
var _puff_tap: bool = false


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_puff_tap = args.has("--puff")
	prefix = ("close_" if args.has("--close") else "") + ("puff_" if _puff_tap else "")
	model = PuffModel.new(_data, false)
	motion = PuffMotion.new(_data)
	motion.reset(model)
	bend = Bend.for_pose(_data, "puff", "small")
	assert(bend != null, "puff/small has no bend entry or weight map")
	if args.has("--close"):
		zoom = bend.radius / motion.r
		panel = Vector2i(600, 480)
	var stage_a: Node2D = _panel(0)
	var stage_b: Node2D = _panel(1)
	rig = RIG.instantiate()
	stage_a.add_child(rig)
	rig.start(model)
	bend.rotation = -bend.heading
	_holder.add_child(bend)
	stage_b.add_child(_holder)
	if args.has("--shots"):
		driven = true
		await SHOTS.new().run(self)
		get_tree().quit(0)


func _process(_delta: float) -> void:
	if not driven:
		tick()


## One 60 Hz frame of the loop on both sides.
func tick() -> void:
	var held: bool = frame % LOOP < HOLD
	var puffing: bool = _puff_tap and frame % LOOP >= PUFF_FROM and frame % LOOP < PUFF_TO
	model.step(held, puffing, STEP)
	var events: Array[Dictionary] = model.drain_events()
	var started: int = Time.get_ticks_usec()
	for event: Dictionary in events:
		rig.react(event)
	rig.show_puff(model, held, STEP)
	var middle: int = Time.get_ticks_usec()
	_show_bend(held, events)
	cost_us = PackedInt64Array([middle - started, Time.get_ticks_usec() - middle])
	frame += 1


# The same motion values today's rig reads (PuffMotion), shown by bending the one pose instead of swapping.
func _show_bend(held: bool, events: Array[Dictionary]) -> void:
	for event: Dictionary in events:
		var reaction: Variant = (_cfg["reactions"] as Dictionary).get(String(event[Events.KEY_NAME]))
		if reaction is Dictionary:
			motion.react(reaction, event)
		bend.drive.kick(String(event[Events.KEY_NAME]))
	var dt: float = motion.read(model, held, STEP)
	var look: Dictionary = _cfg["swim_look"]
	var sway: float = motion.wave(motion.clock(float(look["sway_hz"])))
	sway = float(look["sink_tilt_deg"]) + float(look["sway_deg"]) * sway
	var turn: float = motion.pitch.value + motion.wobble.value + motion.swim * float(look["tilt_deg"])
	turn += motion.sink * sway
	_holder.rotation_degrees = turn
	bend.scale = Vector2.ONE * motion.r / bend.radius
	_values.swim = motion.swim
	_values.held = held
	_values.rise = clampf(-model.swim.vy / _rise_top, 0.0, 1.0)
	_values.size = motion.a
	_values.puffing = model.puffing
	_values.boost = motion.jet
	_values.pitch_deg = turn
	_values.squash = motion.squash.value
	bend.bend(_values, dt)
	_holder.position = bend.drive.bob
	_holder.scale = Vector2.ONE * bend.drive.lungs


# A captioned viewport with water behind; returns the zoomed stage the character goes on.
func _panel(i: int) -> Node2D:
	var box := SubViewportContainer.new()
	box.position = Vector2(20 + i * (panel.x + 20), 40)
	add_child(box)
	var view := SubViewport.new()
	view.size = panel
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	box.add_child(view)
	views.append(view)
	var water := ColorRect.new()
	water.color = WATER
	water.size = panel
	view.add_child(water)
	var stage := Node2D.new()
	stage.position = Vector2(panel) * 0.5
	stage.scale = Vector2.ONE * zoom
	view.add_child(stage)
	var caption := Label.new()
	caption.text = NAMES[i]
	caption.position = Vector2(box.position.x, 10)
	add_child(caption)
	return stage
