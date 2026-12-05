extends GutTest
## The shield shows its top speed on itself (the developer: a separate bow wave in front read as a sticker): near full
## speed its leading rim brightens and its trailing rim softens, and little bubbles peel off its front outline and slide
## back. None of it for an ordinary boost, faint in FEVER, strongest in Mega, eased in with no pop; a sudden stop
## throws one burst of spray.

const RIG := preload("res://scenes/actors/puff/puff_rig.tscn")
const TuningScript := preload("res://autoload/tuning.gd")
const STEP := 1.0 / 60.0

var _data: TuningData = TuningScript.load_all()


# A shielded rig settled at `feel` for two seconds.
func _at(feel: float, shielded: bool = true) -> Array:
	var model := PuffModel.new(_data, false)
	var rig: PuffRig = RIG.instantiate()
	add_child_autofree(rig)
	rig.start(model)
	if shielded:
		model.take_shield()
	rig.speed_feel = feel
	_steps(rig, model, 2.0)
	return [model, rig]


func _steps(rig: PuffRig, model: PuffModel, seconds: float) -> void:
	for _i: int in roundi(seconds / STEP):
		model.step(false, false, STEP)
		model.oxygen.level = model.oxygen.capacity
		# Mid-lane, so no seabed thud (a bump sprays) gets in the way.
		model.swim.y = 270.0
		for event: Dictionary in model.drain_events():
			rig.react(event)
		rig.show_puff(model, false, STEP)


func _look(rig: PuffRig) -> ShieldSpeedLook:
	return rig.shield().speed_look()


# Drops born over `seconds` more at the same feel.
func _born(rig: PuffRig, model: PuffModel, seconds: float) -> int:
	var before: int = _look(rig).spray.born
	_steps(rig, model, seconds)
	return _look(rig).spray.born - before


func _rim_rush(rig: PuffRig) -> float:
	var mat: ShaderMaterial = _look(rig).teardrop.material
	return float(mat.get_shader_parameter(&"rush"))


func test_none_at_a_boost_faint_in_fever_strongest_in_mega() -> void:
	var amounts: Array[float] = []
	var drops: Array[int] = []
	for feel: float in [0.7, 0.75, 1.0]:
		var made: Array = _at(feel)
		drops.append(_born(made[1], made[0], 2.0))
		amounts.append(_rim_rush(made[1]))
	assert_eq(amounts[0], 0.0, "the rim showed speed at an ordinary boost")
	assert_eq(drops[0], 0, "spray at an ordinary boost")
	assert_between(amounts[1], 0.1, 0.6, "FEVER's rim should show its speed faintly")
	assert_gt(drops[1], 0, "FEVER should throw a little spray")
	assert_almost_eq(amounts[2], 1.0, 0.01, "Mega's rim should show it fully")
	assert_lt(drops[1] * 3, drops[2], "FEVER's spray should be much sparser than Mega's")


func test_it_eases_in_and_out_with_no_pop() -> void:
	var made: Array = _at(0.0)
	var last: float = 0.0
	for feel: float in [1.0, 0.0]:
		made[1].speed_feel = feel
		for _i: int in roundi(3.0 / STEP):
			_steps(made[1], made[0], STEP)
			var now: float = _rim_rush(made[1])
			assert_lte(absf(now - last), 0.05, "the rim's speed look popped")
			last = now
	assert_eq(last, 0.0, "the rim's speed look should be gone after slowing down")


func test_spray_only_comes_off_the_front_outline() -> void:
	var made: Array = _at(1.0)
	var spray: ShieldSpray = _look(made[1]).spray
	var cfg: Dictionary = _data.table("puff_rig.shield.spray")
	var out: float = 1.0 + float(cfg["out_r"])
	made[1].shield().brake()
	_steps(made[1], made[0], 1.0)
	assert_gt(spray.births.size(), 5, "too few drops to judge")
	for born: Vector2 in spray.births:
		assert_lte(absf(rad_to_deg(born.angle())), 75.0, "a drop was born off the back of the bubble")
		var edge: float = ShieldFit.edge_at(ShieldFit.rim("speed"), born.angle()) * out
		assert_almost_eq(born.length(), edge, 0.01, "a drop was born off the outline")


func test_a_sudden_stop_sprays_once_and_a_gentle_slow_down_never() -> void:
	var made: Array = _at(1.0)
	var spray: ShieldSpray = _look(made[1]).spray
	assert_eq(spray.bursts, 0, "a burst while cruising at top speed")
	for k: int in 120:
		made[1].speed_feel = 1.0 - 0.6 * float(k) / 120.0
		_steps(made[1], made[0], STEP)
	assert_eq(spray.bursts, 0, "a gentle slow-down threw a burst")
	var stop: Array = _at(1.0)
	stop[1].speed_feel = 0.2
	_steps(stop[1], stop[0], 1.5)
	assert_eq(_look(stop[1]).spray.bursts, 1, "a sudden stop should spray once")


func test_a_hit_at_speed_sprays_and_leaves_nothing() -> void:
	var made: Array = _at(1.0)
	assert_false((made[0] as PuffModel).hit(), "the shield takes the hit")
	_steps(made[1], made[0], 3.0)
	var spray: ShieldSpray = _look(made[1]).spray
	assert_eq(spray.bursts, 1, "the hit should spray once")
	for drop: Node in spray.get_children():
		assert_false((drop as CanvasItem).visible, "a drop was left floating")


func test_no_spray_without_a_shield() -> void:
	var made: Array = _at(1.0, false)
	assert_eq(_born(made[1], made[0], 2.0), 0, "spray with no shield")
