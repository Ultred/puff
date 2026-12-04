class_name PuffRig
extends Node2D
## Puff's view: whole-body poses cut from the approved sheets, picked by the model's state and scaled so the ball
## always matches the model's radius, with a procedural layer on top (tilt, squash and stretch, springs kicked by
## events) and the bend underneath: one BendDrive shared by every bent pose gives the breath, bob, tail, fins, cheeks
## and the blink-like pulse, so the idle life carries straight across a swap. A pose change is a cut hidden under a
## squash pulse (PoseSwap), never a cross-fade; swimming and sinking are tilt and flutter on the pose that is up.
## Only Squash scales non-uniformly (the squash spring, 0.75-1.3); every tint is summed here (R8, R12).

const TuningScript := preload("res://autoload/tuning.gd")

@export var fever_color: Color = Color.WHITE
@export var mega_color: Color = Color.WHITE
@export var placeholder_fill: Color = Color.WHITE
@export var placeholder_line: Color = Color.BLACK

var motion: PuffMotion
var poses := PuffPoses.new()
## The idle life every bent pose shows; a face layer under Squash/Shape/Face reads the same drive (eye_squash, pulse).
var drive: BendDrive
## The pose on screen.
var pose: String = ""
## How many times the picture has changed since start (the pop test counts them).
var swaps: int = 0

var _picker: PosePicker
var _swap: PoseSwap
var _cfg: Dictionary
var _reactions: Dictionary
var _values := BendDrive.Values.new()

@onready var _squash: Node2D = $Squash
@onready var _shape: Node2D = $Squash/Shape
@onready var _face: Node2D = $Squash/Shape/Face
@onready var _shield: ShieldRing = $Shield


func _ready() -> void:
	var data: TuningData = _tuning()
	_cfg = data.table("puff_rig")
	_reactions = _cfg["reactions"]
	motion = PuffMotion.new(data)
	drive = BendDrive.new(data.table("bend.drive"))
	_picker = PosePicker.new(_cfg)
	poses.build(_shape, PosePicker.wanted(_cfg), placeholder_fill, placeholder_line, data, drive)
	# The face rides the body's breath and bob, drawn over whichever pose is up.
	_shape.move_child(_face, -1)
	_swap = PoseSwap.new(_cfg["swap"])
	_shield.setup(_cfg["shield"])


## A new run: everything settles on the model's current state, with no blend from the last run.
func start(model: PuffModel) -> void:
	motion.reset(model)
	drive.reset()
	_picker.reset(motion.a)
	_swap.snap(_picker.pick(motion, poses, "", 0.0))
	swaps = 0
	show_puff(model, false, 0.0)


func show_puff(model: PuffModel, swim_held: bool, delta: float) -> void:
	var dt: float = motion.read(model, swim_held, delta)
	_show_pose(dt)
	_step_drive(model, swim_held, dt)
	_pose_layer()


## A model event; its look comes from data/puff_rig.json "reactions" and data/bend.json "drive.kicks", so an event
## with no entry in either shows nothing.
func react(event: Dictionary) -> void:
	var name: String = String(event[Events.KEY_NAME])
	var reaction: Variant = _reactions.get(name)
	var strength: float = 1.0
	if reaction is Dictionary:
		motion.react(reaction, event)
		_picker.react(reaction)
		strength = PuffMotion.strength_of(reaction, event)
	drive.kick(name, strength)


## True on the frame the picture changed.
func swapped() -> bool:
	return _swap.swapped


func _show_pose(dt: float) -> void:
	var wanted: String = _picker.pick(motion, poses, _swap.shown, dt)
	_swap.step(wanted, _picker.rank(wanted) > _picker.rank(_swap.shown), dt)
	if _swap.swapped:
		swaps += 1
	pose = _swap.shown
	poses.fit(motion.r)
	for i: int in poses.sprites.size():
		poses.sprites[i].visible = poses.names[i] == pose


# The drive steps on the rig's own delta (0 in a hit-stop) and only the pose that is up uploads it.
func _step_drive(model: PuffModel, swim_held: bool, dt: float) -> void:
	var m: PuffMotion = motion
	_values.swim = m.swim
	_values.held = swim_held
	_values.rise = m.rise
	_values.size = m.a
	_values.puffing = model.puffing and not model.is_over
	_values.boost = m.jet
	_values.pitch_deg = _turn_deg() - m.faint * float(_cfg["faint"]["roll_deg"])
	_values.busy = _swap.busy()
	drive.step(_values, dt)
	var bend: Bend = poses.bend_of(pose)
	if bend != null:
		bend.show_drive()


func _pose_layer() -> void:
	var base: Dictionary = _cfg["base"]
	var faint: Dictionary = _cfg["faint"]
	var look: Dictionary = _cfg["swim_look"]
	var limits: Dictionary = _cfg["springs"]["squash"]
	var m: PuffMotion = motion
	# The swap pulse squashes along y; x takes the inverse so the ball keeps its area through the cut.
	var flutter: float = 1.0 + float(look["flutter"]) * m.swim * m.wave(m.clock(float(look["flutter_hz"])))
	var stretch: float = clampf(m.squash.value * flutter / _swap.squash(), float(limits["min"]), float(limits["max"]))
	_squash.scale = Vector2(stretch, 1.0 / stretch)
	_squash.rotation_degrees = _turn_deg()
	var jitter: float = float(base["fever_jitter_px"]) * m.fever
	_squash.position = Vector2(jitter * sin(m.jitter), jitter * cos(m.jitter * 1.3) - m.faint * float(faint["float_px"]))
	# The drive's breath and bob fade with the base layer, as the rest of the idle life does on a faint.
	var breath: float = 1.0 + (drive.lungs - 1.0) * m.base
	var throb_share: float = smoothstep(float(base["throb_from_a"]), 1.0, m.a)
	var throb: float = 1.0 + float(base["throb_scale"]) * throb_share * m.wave(m.clock(float(base["throb_hz"])))
	_shape.scale = Vector2.ONE * breath * throb
	_shape.position = drive.bob * m.base
	_squash.modulate = _tint()
	_shield.show_ring(m.r * breath + float(_cfg["shield"]["gap"]), m.shield)


# The whole body's turn: pitch, wobble, the swim and sink lean, and the faint's roll.
func _turn_deg() -> float:
	var look: Dictionary = _cfg["swim_look"]
	var m: PuffMotion = motion
	var sway: float = float(look["sink_tilt_deg"]) + float(look["sway_deg"]) * m.wave(m.clock(float(look["sway_hz"])))
	var lean: float = m.swim * float(look["tilt_deg"]) + m.sink * sway
	return m.pitch.value + m.wobble.value + lean + m.faint * float(_cfg["faint"]["roll_deg"])


# The game's Tuning autoload when there is one; tools run with -s load the same files themselves.
func _tuning() -> TuningData:
	var autoload: Node = get_node_or_null(^"/root/Tuning")
	return autoload.get(&"data") if autoload != null else TuningScript.load_all()


# One owner for the rig's colour: FEVER and Mega glows, a flash and the hurt flicker add up here and nowhere else.
func _tint() -> Color:
	var tint: Color = _glow(Color.WHITE, fever_color, motion.fever, _cfg["fever_glow"])
	tint = _glow(tint, mega_color, motion.mega, _cfg["mega_glow"])
	var bright: float = 1.0 + motion.flash * float(_cfg["flash"]["brighten"])
	var flicker: Dictionary = _cfg["flicker"]
	var dip: float = 0.5 - 0.5 * cos(motion.clock(float(flicker["hz"])))
	tint.a = 1.0 - motion.flicker * float(flicker["depth"]) * dip
	return Color(tint.r * bright, tint.g * bright, tint.b * bright, tint.a)


func _glow(from: Color, to: Color, level: float, glow: Dictionary) -> Color:
	var pulse: float = 0.5 + 0.5 * sin(motion.clock(float(glow["hz"])))
	return from.lerp(to, level * float(glow["amount"]) * pulse)
