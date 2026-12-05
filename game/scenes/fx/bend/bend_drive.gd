class_name BendDrive
extends RefCounted
## Turns a character's continuous values into the amounts every Bend of that character shows: phases that never stop
## (breath, bob, tail swish, fin flutter, body wave), springs that answer on the same frame, and BendIdle's pulse and
## drifts. One drive per character, shared by all its poses, so nothing resets on a pose swap.
## Amplitudes ease down toward `big_share` as the character grows (a big body is heavier). Numbers: data/bend.json.


## What the character is doing this frame; every field is continuous except the two flags.
class Values:
	## Swim 0..1, eased by the rig, and whether the thumb is down this frame (a press kicks the tail at once).
	var swim: float = 0.0
	var held: bool = false
	## Rising speed 0..1 of the top rise speed.
	var rise: float = 0.0
	## Size 0 (small) .. 1 (full).
	var size: float = 0.0
	var puffing: bool = false
	var boost: float = 0.0
	## The body's whole turn in degrees, so the tail can trail it.
	var pitch_deg: float = 0.0
	## A squash the drive should apply itself (1 = none); a rig that squashes its own node passes 1.
	var squash: float = 1.0
	## A pose swap is under way: no pulse starts.
	var busy: bool = false
	## Forward speed 0..1: the tail and fins beat faster with it.
	var speed: float = 0.0
	## Out of breath 0..1: slower, heavier fin strokes.
	var tired: float = 0.0


## Tail turn in radians about its root.
var tail_angle: float = 0.0
## One turn per fin slot (slot_index), radians.
var fin_angles := PackedFloat32Array()
## Cheek and belly swell, as a share of the distance from the ball centre.
var cheek_swell: float = 0.0
## Body wave height as a share of the pose's ball radius, and its phase.
var wave_amp: float = 0.0
var wave_phase: float = 0.0
var body_scale := Vector2.ONE
## The whole body's breath (uniform scale) and bob (px in the holder's space), for the node that holds the pose.
var lungs: float = 1.0
var bob := Vector2.ZERO
## The body's small counter-turn against each tail stroke, in degrees, for the node that holds the pose.
var rock_deg: float = 0.0
var idle: BendIdle

var _cfg: Dictionary
var _slots: Array = []
## One spring per fin slot: the fin follows its stroke with a little lag and overshoot, as a solid fin would.
var _fin_follow: Array[Spring] = []
var _tail: Spring
var _cheek: Spring
var _wave: Spring
var _tail_phase: float = 0.0
var _fin_phase: float = 0.0
var _breath: float = 0.0
var _bob: float = 0.0
var _was_held: bool = false


func _init(cfg: Dictionary) -> void:
	_cfg = cfg
	_slots = (cfg["fins"]["slots"] as Dictionary).keys()
	fin_angles.resize(_slots.size())
	for _slot: Variant in _slots:
		_fin_follow.append(Spring.new(cfg["fins"]["follow"], 0.0))
	_tail = Spring.new(cfg["tail"]["spring"], 0.0)
	_cheek = Spring.new(cfg["cheek"]["spring"], 0.0)
	_wave = Spring.new(cfg["wave"]["spring"], 0.0)
	idle = BendIdle.new(cfg)
	reset()


## Index of a fin slot name ("top", "near", "far"), or -1.
func slot_index(slot: String) -> int:
	return _slots.find(slot)


## Everything back to rest with phases at 0 (a new run); the seed makes the pulses and drifts repeat.
func reset(seed_offset: int = 0) -> void:
	for spring: Spring in [_tail, _cheek, _wave]:
		spring.settle(0.0)
	for spring: Spring in _fin_follow:
		spring.settle(0.0)
	_tail_phase = 0.0
	_fin_phase = 0.0
	_breath = 0.0
	_bob = 0.0
	_was_held = false
	wave_phase = 0.0
	idle.reset(int(_cfg["seed"]) + seed_offset)
	tail_angle = 0.0
	fin_angles.fill(0.0)
	cheek_swell = 0.0
	wave_amp = 0.0
	body_scale = Vector2.ONE
	lungs = 1.0
	bob = Vector2.ZERO
	rock_deg = 0.0


## A named event's kick from data/bend.json "drive.kicks" (tail in deg/s, cheek in swell/s); unknown names do nothing.
func kick(event: String, strength: float = 1.0) -> void:
	var entry: Dictionary = (_cfg["kicks"] as Dictionary).get(event, {})
	_tail.kick(float(entry.get("tail", 0.0)) * strength)
	_cheek.kick(float(entry.get("cheek", 0.0)) * strength)


func step(v: Values, dt: float) -> void:
	idle.step(v.busy, dt)
	var heavy: float = lerpf(1.0, float(_cfg["big_share"]), clampf(v.size, 0.0, 1.0))
	var breath: Dictionary = _cfg["breath"]
	var bob_cfg: Dictionary = _cfg["bob"]
	_breath += TAU / float(breath["period_s"]) * dt
	_bob += TAU / float(bob_cfg["period_s"]) * dt
	var depth: float = heavy * (1.0 + idle.breath)
	lungs = 1.0 + float(breath["scale"]) * depth * sin(_breath)
	# The bob is fullest at rest; swimming strokes take over from it.
	var bob_px: float = float(bob_cfg["px"]) + float(bob_cfg["rest_px"]) * (1.0 - clampf(v.swim, 0.0, 1.0))
	bob = (Vector2(0.0, bob_px * sin(_bob)) + idle.bob) * heavy
	var squash: float = maxf(v.squash, 0.01)
	body_scale = Vector2(squash, 1.0 / squash)
	_step_tail(v, heavy, dt)
	_step_fins(v, heavy, dt)
	var pulse: Dictionary = _cfg["pulse"]
	_cheek.target = float(_cfg["cheek"]["puffing"]) * (1.0 if v.puffing else 0.0)
	_cheek.step(dt)
	var belly: float = float(breath["belly"]) * depth * (0.5 + 0.5 * sin(_breath))
	cheek_swell = _cheek.value + belly + float(pulse["cheek"]) * idle.pulse
	var wave: Dictionary = _cfg["wave"]
	_wave.target = float(wave["idle_r"]) * heavy + float(wave["rise_r"]) * clampf(v.rise, 0.0, 1.0)
	_wave.target += float(wave["swim_r"]) * clampf(v.swim, 0.0, 1.0) * heavy
	_wave.step(dt)
	wave_amp = _wave.value
	wave_phase += TAU * float(wave["hz"]) * dt


# The tail trails the body's turn through a spring (overlap), swishes faster with swim, and a press kicks it at once.
func _step_tail(v: Values, heavy: float, dt: float) -> void:
	var tail: Dictionary = _cfg["tail"]
	if v.held and not _was_held:
		_tail.kick(float(tail["press_kick"]))
	_was_held = v.held
	_tail.target = v.pitch_deg
	_tail.step(dt)
	var hz: float = lerpf(float(tail["idle_hz"]), float(tail["swim_hz"]), v.swim)
	hz *= (1.0 + float(tail["speed_rate"]) * v.speed) * (1.0 - float(tail["tired_rate"]) * v.tired)
	_tail_phase += TAU * hz * dt
	var deg: float = lerpf(float(tail["idle_deg"]), float(tail["swim_deg"]), v.swim) + float(tail["speed_deg"]) * v.speed
	var swish: float = deg * heavy * sin(_tail_phase)
	rock_deg = -swish * float(tail["rock_share"])
	var trail: float = (_tail.value - v.pitch_deg) * float(tail["lag_share"])
	tail_angle = deg_to_rad(swish + trail + idle.tail_deg * heavy + v.boost * float(tail["boost_deg"]))


func _step_fins(v: Values, heavy: float, dt: float) -> void:
	var fins: Dictionary = _cfg["fins"]
	var rate: float = lerpf(float(fins["idle_hz"]), float(fins["swim_hz"]), v.swim) * (1.0 + idle.fin_rate)
	rate *= (1.0 + float(fins["speed_rate"]) * v.speed) * (1.0 - float(fins["tired_rate"]) * v.tired)
	_fin_phase += TAU * rate * dt
	var amp: float = lerpf(float(fins["idle_deg"]), float(fins["swim_deg"]), v.swim) * heavy
	amp *= 1.0 + float(fins["tired_amp"]) * v.tired
	for i: int in _slots.size():
		var slot: Dictionary = fins["slots"][_slots[i]]
		var beat: float = amp * float(slot["amp"]) * sin(_fin_phase * float(slot["rate"]) + float(slot["phase"]))
		_fin_follow[i].target = beat + float(slot["fold"]) * float(fins["fold_deg"]) * v.boost
		_fin_follow[i].step(dt)
		fin_angles[i] = deg_to_rad(_fin_follow[i].value)
