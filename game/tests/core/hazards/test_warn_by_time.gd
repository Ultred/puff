extends GutTest
## Warn by time, not distance: at top speed every hazard still warns its warn_ahead_s before it can hit, the run is
## placed far enough ahead for that, and slow play keeps the old distances.

const Kit := preload("res://tests/core/hazards/hazard_kit.gd")


## The fastest Puff goes: the last ramp speed at the boost cap at full FLOW (or a Mega dash), in FEVER.
func _top_speed() -> float:
	var flow: float = Kit.num("puff.flow.max_level")
	var boost_cap: float = Kit.num("puff.jet.speed_cap") + Kit.num("puff.jet.speed_cap_per_flow") * flow
	var mega: float = Kit.num("puff.mega.speed_min") + Kit.num("puff.mega.speed_gain")
	var flow_factor: float = 1.0 + Kit.num("puff.speed.flow_bonus") * flow + Kit.num("puff.speed.fever_bonus")
	return Kit.num("puff.speed.ramp_max") * maxf(boost_cap, mega) * flow_factor


func _lead_at(kind: StringName, speed: float, args: Dictionary, at_y: float) -> Dictionary:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff(at_y)
	Kit.set_size(puff, 0.0)
	puff.speed = speed
	var ahead: float = speed * 3.0 + 800.0
	var hazard: Hazard = Kit.place(field, kind, puff, ahead, args)
	return {"lead": Kit.warning_lead(puff, field, hazard, 5.0, speed), "need": hazard.warn_ahead_s()}


func test_every_placed_hazard_warns_its_time_ahead_at_top_speed() -> void:
	var top: float = _top_speed()
	assert_gt(top, 1500.0, "top speed really is fast")
	var cases: Dictionary = {
		&"shark": {"y": 250.0}, &"net": {"variant": "full"}, &"jelly": {"y": 250.0}, &"clam": {"cy": 250.0},
	}
	# A small Puff that slips or swims clear, so each hazard stays able to hit for a while instead of being beaten.
	for kind: StringName in cases:
		var got: Dictionary = _lead_at(kind, top, cases[kind], 450.0 if kind == &"shark" else 250.0)
		assert_gte(got["lead"], got["need"] - Kit.STEP, "%s warns %.2f s ahead at %d px/s" % [kind, got["lead"], top])


func test_a_moray_at_top_speed_never_bites_before_its_warning_time() -> void:
	var got: Dictionary = _lead_at(&"moray", _top_speed(), {}, 430.0)
	assert_true(got["lead"] < 0.0 or got["lead"] >= got["need"] - Kit.STEP, "outran, or warned in time")


func test_slow_play_keeps_the_old_warning_distance() -> void:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff()
	puff.speed = 100.0
	var shark: Hazard = Kit.place(field, &"shark", puff, 1100.0, {"y": 250.0})
	var floor_px: float = field.width + Kit.num("hazards.kinds.shark.warn_px") - puff.puff_x
	var reach: float = puff.size.radius - Kit.num("hazards.kinds.shark.front_gap")
	assert_eq(shark.warn_distance(puff, floor_px, Kit.num("hazards.kinds.shark.swim_speed"), reach), floor_px)


func test_the_generator_places_hazards_in_time_to_warn_at_top_speed() -> void:
	var top: float = _top_speed()
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff()
	var generator := Generator.new(Kit.tuning(), Kit.rng(3))
	var known: Dictionary = {}
	var checked: int = 0
	# What the run starts with is placed before Puff moves; the rule is for what comes into reach at speed.
	puff.speed = top
	generator.advance(puff, field)
	for hazard: Hazard in field.hazards:
		known[hazard] = true
	for _i: int in _steps(20.0):
		puff.speed = top
		puff.distance += top * Kit.STEP
		generator.advance(puff, field)
		for hazard: Hazard in field.hazards:
			if hazard.group <= 0 or known.has(hazard):
				continue
			known[hazard] = true
			var ahead: float = hazard.x - puff.distance - puff.puff_x
			assert_gte(ahead, top * hazard.warn_ahead_s(), "%s placed %d px ahead" % [hazard.kind, ahead])
			checked += 1
	assert_gt(checked, 10)


func test_a_picks_own_spacing_widens_with_speed() -> void:
	var placer := GeneratorPlacer.new(Kit.tuning(), Kit.rng())
	var ref: float = Kit.num("generator.combo_ref_px_per_s")
	assert_eq(placer.stretch(ref * 0.5), 1.0, "slow play keeps the layout")
	assert_almost_eq(placer.stretch(ref * 3.0), 3.0, 0.0001)


func _steps(seconds: float) -> int:
	return roundi(seconds / Kit.STEP)
