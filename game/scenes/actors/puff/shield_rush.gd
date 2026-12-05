class_name ShieldRush
extends RefCounted
## How much the shield shows its speed on itself, near top speed only: none for an ordinary boost, faint in FEVER, full
## in Mega ("levels" on the run's speed feel), easing in and a little slower out so it never pops. It drives the rim's
## look (ShieldDepth's shader: a brighter, crisper leading rim, a softer trailing one, a glint sliding nose to tail), a
## touch more stretch, and the spray off the front rim (ShieldSpray); a sudden drop in the feel is a stop that sprays
## once. Numbers: data/puff_rig.json "shield.rush".

## How much shows, 0..1, and where the glint is on its slide (0 nose .. 1 tail).
var amount: float = 0.0
var glint: float = 0.0

var _cfg: Dictionary
var _feel: float = 0.0


func _init(cfg: Dictionary) -> void:
	_cfg = cfg


func reset() -> void:
	amount = 0.0
	glint = 0.0
	_feel = 0.0


## `feel` the run's speed feel, `blend` the teardrop's share (it only shows on the teardrop); true when the feel fell
## fast enough to be a sudden stop.
func step(feel: float, blend: float, dt: float) -> bool:
	var falling: float = (_feel - feel) / dt
	_feel = feel
	var want: float = Ease.curve(_cfg["levels"], feel) * smoothstep(float(_cfg["after_blend"]), 1.0, blend)
	amount = move_toward(amount, want, float(_cfg["in_per_s" if want > amount else "out_per_s"]) * dt)
	glint = fposmod(glint + dt / float(_cfg["glint"]["s"]), 1.0)
	return falling >= float(_cfg["stop_rate"])


## The eased share the look draws with.
func shown() -> float:
	return smoothstep(0.0, 1.0, amount)


## The bubble's extra stretch along its way at this amount.
func stretch() -> float:
	return 1.0 + float(_cfg["stretch"]) * shown()
