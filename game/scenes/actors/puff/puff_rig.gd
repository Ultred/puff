class_name PuffRig
extends Node2D
## Puff's view: the puff-up (and, after a big boost, deflate) strips cut from the approved sheets, shown by the
## model's continuous size as one inflating body (PuffBody) and scaled so the ball always matches the radius
## (through a spring, so it settles with a little overshoot), with a procedural layer on top (tilt, rock, squash and
## stretch, springs kicked by events) and the bend underneath: one BendDrive shared by every bent pose gives the
## breath, bob, tail, fins and cheeks, so the life carries straight across a blend. Each puff-up frame carries its
## face (PuffFace), driven by one FaceLook (blinks, moods swapped behind a blink). Only death's drawings (faint,
## caught) are cuts under a squash pulse (PoseSwap). Only Squash scales non-uniformly (the squash spring,
## 0.75-1.3); every tint is summed here.

const TuningScript := preload("res://autoload/tuning.gd")
## The swap's name for "the blended size drawings".
const BODY := "body"

@export var fever_color: Color = Color.WHITE
@export var mega_color: Color = Color.WHITE
@export var gasp_color: Color = Color.WHITE
@export var placeholder_fill: Color = Color.WHITE
@export var placeholder_line: Color = Color.BLACK

var motion: PuffMotion
var poses := PuffPoses.new()
## The idle life every bent pose shows.
var drive: BendDrive
## The pose on screen.
var pose: String = ""
## How many times the picture has changed since start (the pop test counts them).
var swaps: int = 0

var _picker: PosePicker
var _swap: PoseSwap
var _body: PuffBody
var _look: FaceLook
var _faces: Array[PuffFace] = []
var _swapped: bool = false
var _cfg: Dictionary
var _reactions: Dictionary
var _values := BendDrive.Values.new()

@onready var _squash: Node2D = $Squash
@onready var _shape: Node2D = $Squash/Shape
@onready var _shield: ShieldRing = $Shield


func _ready() -> void:
	var data: TuningData = _tuning()
	_cfg = data.table("puff_rig")
	_reactions = _cfg["reactions"]
	motion = PuffMotion.new(data)
	drive = BendDrive.new(data.table("bend.drive"))
	_picker = PosePicker.new(_cfg)
	_body = PuffBody.new(_cfg)
	var wanted: Array[String] = _body.stages + _body.deflate + PosePicker.wanted(_cfg)
	poses.build(_shape, wanted, placeholder_fill, placeholder_line, data, drive)
	_swap = PoseSwap.new(_cfg["swap"])
	_look = FaceLook.new(_cfg)
	_add_faces()
	_shield.setup(_cfg["shield"])


## A new run: everything settles on the model's current state, with no blend from the last run.
func start(model: PuffModel) -> void:
	motion.reset(model)
	drive.reset()
	_picker.reset()
	_body.reset(motion.a)
	_look.reset()
	_swap.snap(_body_or(_picker.pick(motion, poses, "", 0.0)))
	swaps = 0
	show_puff(model, false, 0.0)


func show_puff(model: PuffModel, swim_held: bool, delta: float) -> void:
	var dt: float = motion.read(model, swim_held, delta)
	_show_pose(model.puffing, dt)
	_step_drive(model, swim_held, dt)
	_look.step(motion, dt)
	for face: PuffFace in _faces:
		face.show_look(_look)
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


## True on the frame the leading picture changed.
func swapped() -> bool:
	return _swapped


## True on a frame the deflate flipbook showed its next drawing.
func played() -> bool:
	return _body.played


## True on a frame the face's pictures changed (a blink step or a mood put on under one).
func face_changed() -> bool:
	return _look.changed


## A face cue ("gasp") on the frame it fires, else "" (data/puff_rig.json "face.moods").
func cue() -> String:
	return _look.cue


func _show_pose(model_puffing: bool, dt: float) -> void:
	var wanted: String = _body_or(_picker.pick(motion, poses, pose, dt))
	_swap.step(wanted, _picker.rank(wanted) > _picker.rank(_swap.shown), dt)
	_body.step(motion.a, model_puffing, dt)
	var body: bool = _swap.shown == BODY
	# A puff-up frame change lands inside a squash kick, so the cross-fade reads as the body swelling.
	if body and _body.flipped != 0:
		motion.squash.kick(float(_cfg["blend"]["kick_up" if _body.flipped > 0 else "kick_down"]))
		motion.kicked = true
	_swapped = _swap.swapped or (body and _body.flipped != 0)
	if _swapped:
		swaps += 1
	pose = _body.lead if body else _swap.shown
	poses.fit(motion.drawn_r)
	# Two fades can overlap (the deflate hand-over), so each drawing's alpha moves at a capped rate; only a cut to a
	# death pose (under its pulse) or the deflate flipbook's next drawing jumps.
	var cut: bool = _swap.swapped or _body.played
	var step: float = float(_cfg["blend"]["alpha_per_s"]) * dt if not cut else 1.0
	for i: int in poses.sprites.size():
		var alpha: float = _body.alpha_of(poses.names[i]) if body else (1.0 if poses.names[i] == pose else 0.0)
		alpha = move_toward(poses.sprites[i].modulate.a, alpha, step) if dt > 0.0 or cut else alpha
		poses.sprites[i].visible = alpha > 0.0
		poses.sprites[i].modulate.a = alpha


# The picker's "" is the body; any other pose (death's) is cut to under a pulse.
func _body_or(wanted: String) -> String:
	return BODY if wanted.is_empty() else wanted


# Each puff-up frame that has cut face overlays gets its face as a child, so it bends, scales and fades with it.
func _add_faces() -> void:
	for name: String in _body.stages:
		var bend: Bend = poses.bend_of(name)
		var entry: Dictionary = PuffFace.entry_for(name)
		if bend == null or entry.is_empty():
			continue
		var face := PuffFace.new()
		face.name = "Face"
		face.setup(entry)
		bend.add_child(face)
		_faces.append(face)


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
	_values.speed = m.speed
	_values.tired = m.gasp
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
	_squash.rotation_degrees = _turn_deg() + drive.rock_deg * m.base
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
	tint = tint.lerp(gasp_color, motion.gasp * float(_cfg["gasp_tint"]["amount"]))
	var bright: float = 1.0 + motion.flash * float(_cfg["flash"]["brighten"])
	var flicker: Dictionary = _cfg["flicker"]
	var dip: float = 0.5 - 0.5 * cos(motion.clock(float(flicker["hz"])))
	tint.a = 1.0 - motion.flicker * float(flicker["depth"]) * dip
	return Color(tint.r * bright, tint.g * bright, tint.b * bright, tint.a)


func _glow(from: Color, to: Color, level: float, glow: Dictionary) -> Color:
	var pulse: float = 0.5 + 0.5 * sin(motion.clock(float(glow["hz"])))
	return from.lerp(to, level * float(glow["amount"]) * pulse)
