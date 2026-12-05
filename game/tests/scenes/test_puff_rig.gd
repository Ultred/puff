extends GutTest
## Puff's rig: it never pops (the pop test, tools/pop_probe.gd), it swaps pictures rarely and never for thumbs alone,
## and the cut poses cover every size stage.

const Probe := preload("res://tools/pop_probe.gd")
const RIG := preload("res://scenes/actors/puff/puff_rig.tscn")
const TuningScript := preload("res://autoload/tuning.gd")
const STEP := 1.0 / 60.0


func test_no_part_jumps_between_frames() -> void:
	var probe: RefCounted = Probe.new()
	var flags: Array[String] = probe.call("run", self)
	assert_eq(flags.size(), 0, "parts popped:\n" + "\n".join(flags.slice(0, 12)))
	var seen: Dictionary = probe.get("seen")
	for state: String in ["boost", "gulp", "hurt", "shield_saved", "fever_start", "mega_start", "faint"]:
		assert_has(seen, state, "the pop test never went through %s" % state)
	var cfg: Dictionary = TuningScript.load_all().table("puff_rig.pop_test")
	var swaps: Array[float] = probe.get("swaps")
	assert_gt(swaps.size(), 0, "the run never swapped a pose, so the swap checks saw nothing")
	assert_lte(probe.call("swap_rate"), float(cfg["swaps_per_s"]), "%d swaps is too many" % swaps.size())
	for i: int in range(1, swaps.size()):
		assert_gte(swaps[i] - swaps[i - 1], float(cfg["swap_gap_s"]) - 0.001, "two swaps at t=%.2f" % swaps[i])


# Swimming and sinking are tilt and flutter, so pressing and letting go at any size never changes the picture.
func test_thumbs_alone_never_swap() -> void:
	var data: TuningData = TuningScript.load_all()
	var low: float = data.num("puff.size.radius_min")
	var high: float = data.num("puff.size.radius_max")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for a: float in [0.0, 0.3, 0.42, 0.7, 1.0]:
		var rig: PuffRig = RIG.instantiate()
		add_child_autofree(rig)
		var model := PuffModel.new(data, true)
		model.size.radius = lerpf(low, high, a)
		rig.start(model)
		var swim: bool = false
		var next: float = 0.0
		for i: int in roundi(8.0 / STEP):
			if i * STEP >= next:
				swim = not swim
				next = i * STEP + rng.randf_range(0.08, 0.5)
			model.step(swim, false, STEP)
			model.drain_events()
			model.size.radius = lerpf(low, high, a)
			rig.show_puff(model, swim, STEP)
		assert_eq(rig.swaps, 0, "swim taps swapped the picture at size %.2f (now %s)" % [a, rig.pose])


# Mega swaps in whole drawings, never pasted faces: the fierce Puff while he holds, the charging Puff while he
# blasts, each one cut (the pop test checks the ball doesn't jump), and his own size drawings once it ends.
func test_mega_swaps_whole_drawings() -> void:
	var data: TuningData = TuningScript.load_all()
	var rig: PuffRig = RIG.instantiate()
	add_child_autofree(rig)
	var model := PuffModel.new(data, true)
	model.size.radius = data.num("puff.size.radius_max")
	rig.start(model)
	var body := PuffBody.new(data.table("puff_rig"))
	assert_eq(rig.pose, body.stages.back(), "a full-size Puff should start on the full drawing")
	model.start_mega()
	_play(rig, model, 1.0, true)
	assert_eq(rig.pose, "fierce_0", "Mega held should show the fierce Puff")
	_play(rig, model, 0.5, false)
	assert_eq(rig.pose, "charge_0", "Mega let go should show the charging Puff")
	assert_lte(rig.swaps, 3, "Mega swapped the picture %d times" % rig.swaps)
	_play(rig, model, 8.0, false)
	assert_false(model.mega.is_active(), "Mega should have run out")
	assert_true(body.stages.has(rig.pose) or body.deflate.has(rig.pose), "after Mega Puff shows %s" % rig.pose)


func _play(rig: PuffRig, model: PuffModel, seconds: float, puff: bool) -> void:
	for _i: int in roundi(seconds / STEP):
		model.step(false, puff, STEP)
		model.oxygen.level = model.oxygen.capacity
		for event: Dictionary in model.drain_events():
			rig.react(event)
		rig.show_puff(model, false, STEP)


func test_the_cut_has_every_size_stage() -> void:
	var data: TuningData = TuningScript.load_all()
	var cfg: Dictionary = data.table("puff_rig")
	var holder := Node2D.new()
	add_child_autofree(holder)
	var poses := PuffPoses.new()
	var body := PuffBody.new(cfg)
	var wanted: Array[String] = body.stages + body.deflate + body.swaps + PosePicker.wanted(cfg)
	poses.build(holder, wanted, data, BendDrive.new(data.table("bend.drive")))
	for pose: String in body.stages + body.deflate + body.swaps:
		assert_true(poses.has(pose), "the cut has no %s frame for Puff" % pose)
	for sprite: Node2D in poses.sprites:
		assert_not_null(sprite.get(&"texture"), "pose %s has no picture" % sprite.name)
	# Every pose with a weight map is bent, so the idle life shows on it.
	for key: String in (data.table("bend.poses") as Dictionary).keys():
		var pose: String = key.get_slice("/", 1)
		if poses.has(pose):
			assert_not_null(poses.bend_of(pose), "pose %s has a weight map but shows as a flat sprite" % pose)


# FEVER is whole looped drawings: the small Puff's happy wiggle, the big Puff's bouncy spiky ball.
func test_fever_swaps_in_its_loops_small_and_big() -> void:
	var data: TuningData = TuningScript.load_all()
	var body := PuffBody.new(data.table("puff_rig"))
	for big: bool in [false, true]:
		var rig: PuffRig = RIG.instantiate()
		add_child_autofree(rig)
		var model := PuffModel.new(data, false)
		rig.start(model)
		var shown: Dictionary = {}
		for _i: int in roundi(2.0 / STEP):
			model.flow.level = data.whole("puff.flow.fever_level")
			model.flow.fever = data.num("puff.flow.fever_s")
			model.step(false, big, STEP)
			model.oxygen.level = model.oxygen.capacity
			model.drain_events()
			rig.show_puff(model, false, STEP)
			shown[rig.pose] = true
		var prefix: String = "fever_big_" if big else "fever_"
		var fever: Array = shown.keys().filter(func(p: String) -> bool:
			return p.begins_with(prefix) and (big or not p.begins_with("fever_big_")))
		assert_gt(fever.size(), 2, "the FEVER loop should run through its drawings, saw %s" % [shown.keys()])
		assert_false(body.stages.has(rig.pose), "Puff in FEVER showed his plain size drawing %s" % rig.pose)


# While FEVER is on Puff never shows a plain face: idle loops, the puff-up, the boost and Mega all use their FEVER
# paintings; FEVER starting mid-puff-up lands on the same size step of the FEVER puff-up.
func test_fever_never_shows_a_plain_face() -> void:
	var data: TuningData = TuningScript.load_all()
	var body := PuffBody.new(data.table("puff_rig"))
	var plain: Array = body.stages + body.deflate + ["fierce_0", "charge_0"]
	for n: int in 5:
		plain.append("charge_fierce_%d" % n)
	var rig: PuffRig = RIG.instantiate()
	add_child_autofree(rig)
	var model := PuffModel.new(data, false)
	rig.start(model)
	var seen: Dictionary = {}
	for i: int in roundi(7.0 / STEP):
		var t: float = i * STEP
		model.flow.level = data.whole("puff.flow.fever_level")
		model.flow.fever = data.num("puff.flow.fever_s")
		if i == roundi(4.0 / STEP):
			model.start_mega()
		model.mega.meter = maxf(model.mega.meter, 40.0) if t > 4.0 else model.mega.meter
		model.step(false, t > 0.5 and t < 2.5 or t > 4.0 and t < 5.0 or t > 6.0, STEP)
		model.oxygen.level = model.oxygen.capacity
		for event: Dictionary in model.drain_events():
			rig.react(event)
		rig.show_puff(model, false, STEP)
		seen[rig.pose.rstrip("0123456789")] = true
		if rig.motion.fever > 0.5:
			assert_false(plain.has(rig.pose), "FEVER showed the plain drawing %s at t=%.2f" % [rig.pose, t])
	for kind: String in ["fever_", "fever_puffup_", "fever_boost_", "fever_big_", "fever_fierce_", "fever_charge_",
		"fever_charge_fierce_"]:
		assert_has(seen, kind, "FEVER never showed its %s drawings" % kind)


func test_fever_starting_mid_puff_up_keeps_the_size_step() -> void:
	var data: TuningData = TuningScript.load_all()
	var rig: PuffRig = RIG.instantiate()
	add_child_autofree(rig)
	var model := PuffModel.new(data, false)
	rig.start(model)
	var before: String = ""
	for i: int in roundi(1.5 / STEP):
		if i == 40:
			before = rig.pose
			model.flow.level = data.whole("puff.flow.fever_level")
			model.flow.fever = data.num("puff.flow.fever_s")
		model.step(false, true, STEP)
		model.oxygen.level = model.oxygen.capacity
		model.drain_events()
		rig.show_puff(model, false, STEP)
		if rig.motion.fever > 0.5 and before.begins_with("puffup_"):
			var step: int = int(before.get_slice("_", 1))
			assert_true(rig.pose.begins_with("fever_"), "FEVER didn't swap the puff-up drawing (%s)" % rig.pose)
			assert_gte(int(rig.pose.get_slice("_", 2) if rig.pose.begins_with("fever_puffup") else "99"), step,
				"FEVER's puff-up went back a size step: %s after %s" % [rig.pose, before])
			return
	fail_test("FEVER never came on during the puff-up")
