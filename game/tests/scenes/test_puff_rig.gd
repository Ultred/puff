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


# A full Puff going Mega keeps his full drawing; the glow, flash and squash show the change.
func test_mega_keeps_the_full_drawing() -> void:
	var data: TuningData = TuningScript.load_all()
	var rig: PuffRig = RIG.instantiate()
	add_child_autofree(rig)
	var model := PuffModel.new(data, true)
	model.size.radius = data.num("puff.size.radius_max")
	rig.start(model)
	var biggest: String = PuffBody.new(data.table("puff_rig")).stages.back()
	assert_eq(rig.pose, biggest, "a full-size Puff should start on the full drawing")
	model.start_mega()
	for _i: int in roundi(2.0 / STEP):
		model.step(false, true, STEP)
		for event: Dictionary in model.drain_events():
			rig.react(event)
		rig.show_puff(model, false, STEP)
	assert_true(model.mega.share() > 0.0, "Mega ended before the check")
	assert_eq(rig.swaps, 0, "a full Puff swapped to %s on Mega" % rig.pose)


func test_the_cut_has_every_size_stage() -> void:
	var data: TuningData = TuningScript.load_all()
	var cfg: Dictionary = data.table("puff_rig")
	var holder := Node2D.new()
	add_child_autofree(holder)
	var poses := PuffPoses.new()
	var body := PuffBody.new(cfg)
	var wanted: Array[String] = body.stages + body.deflate + PosePicker.wanted(cfg)
	poses.build(holder, wanted, Color.WHITE, Color.BLACK, data, BendDrive.new(data.table("bend.drive")))
	assert_eq(poses.is_placeholder, not FileAccess.file_exists(PuffPoses.PATH), "placeholders only until the cut lands")
	for pose: String in body.stages + body.deflate:
		assert_true(poses.has(pose), "the cut has no %s frame for Puff" % pose)
	for sprite: Node2D in poses.sprites:
		assert_not_null(sprite.get(&"texture"), "pose %s has no picture" % sprite.name)
	# Every pose with a weight map is bent, so the idle life shows on it.
	for key: String in (data.table("bend.poses") as Dictionary).keys():
		var pose: String = key.get_slice("/", 1)
		if not poses.is_placeholder and poses.has(pose):
			assert_not_null(poses.bend_of(pose), "pose %s has a weight map but shows as a flat sprite" % pose)
