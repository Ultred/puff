extends GutTest
## The bend (scenes/fx/bend): at rest it is the painted pose, untouched; driven hard it never makes a vertex jump
## between two frames on any pose; its blink-like pulse never starts during a pose swap.

const TuningScript := preload("res://autoload/tuning.gd")
const STEP := 1.0 / 60.0

var _data: TuningData = TuningScript.load_all()


func test_rest_draws_the_pose_as_painted() -> void:
	for bend: Bend in _bends(null):
		var drawn: PackedVector2Array = BendMirror.points(bend, 1)
		var most: float = 0.0
		for i: int in drawn.size():
			most = maxf(most, drawn[i].distance_to(bend.rest_points[i]))
		assert_lt(most, 1.0e-3, "%s moves a vertex %.4f px at rest" % [bend.name, most])


# One drive for every pose, as the rig shares it, through seeded rough input: thumbs, growth, boosts and kicks.
func test_no_vertex_jumps_between_frames() -> void:
	var cfg: Dictionary = _data.table("bend")
	var drive := BendDrive.new(cfg["drive"])
	var bends: Array[Bend] = _bends(drive)
	assert_gt(bends.size(), 0, "no pose has a bend entry")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var v := BendDrive.Values.new()
	var last: Array[PackedVector2Array] = []
	last.resize(bends.size())
	var worst: float = 0.0
	var where: String = ""
	var kicks: Array = (cfg["drive"]["kicks"] as Dictionary).keys()
	var jet: float = 0.0
	for f: int in roundi(float(cfg["check"]["seconds"]) / STEP):
		if f % 12 == 0:
			v.held = rng.randf() < 0.5
			v.puffing = rng.randf() < 0.4
			v.rise = rng.randf()
			jet = rng.randf() if rng.randf() < 0.3 else 0.0
			if rng.randf() < 0.4:
				drive.kick(String(kicks[rng.randi_range(0, kicks.size() - 1)]))
		# The rig eases every value it hands over (data/puff_rig.json "smooth_s"); these rates are about as quick.
		v.swim = move_toward(v.swim, 1.0 if v.held else 0.0, 6.0 * STEP)
		v.boost = move_toward(v.boost, jet, 8.0 * STEP)
		v.size = clampf(v.size + rng.randf_range(-0.6, 0.6) * STEP, 0.0, 1.0)
		v.pitch_deg = move_toward(v.pitch_deg, rng.randf_range(-12.0, 8.0), 120.0 * STEP)
		v.busy = f % 90 < 8
		drive.step(v, STEP)
		for i: int in bends.size():
			var now: PackedVector2Array = _game_px(bends[i], int(cfg["check"]["every"]))
			for k: int in now.size() if not last[i].is_empty() else 0:
				if now[k].distance_to(last[i][k]) > worst:
					worst = now[k].distance_to(last[i][k])
					where = "%s at frame %d" % [bends[i].name, f]
			last[i] = now
	assert_lte(worst, float(cfg["check"]["vertex_px"]), "a vertex moved %.2f game px in one frame (%s)" % [worst, where])


func test_pulse_waits_for_the_swap() -> void:
	var drive := BendDrive.new(_data.table("bend.drive"))
	var v := BendDrive.Values.new()
	v.busy = true
	for _f: int in roundi(10.0 / STEP):
		drive.step(v, STEP)
		assert_eq(drive.idle.pulse, 0.0, "a pulse started during a swap")
	v.busy = false
	var pulsed: bool = false
	for _f: int in roundi(1.0 / STEP):
		drive.step(v, STEP)
		pulsed = pulsed or drive.idle.pulse > 0.0
	assert_true(pulsed, "the held-back pulse never came once the swap ended")


func _bends(drive: BendDrive) -> Array[Bend]:
	var out: Array[Bend] = []
	for key: String in (_data.table("bend.poses") as Dictionary).keys():
		var bend: Bend = Bend.for_pose(_data, key.get_slice("/", 0), key.get_slice("/", 1), drive)
		assert_not_null(bend, "%s has no pose, entry or weight map" % key)
		if bend != null:
			bend.name = key.replace("/", "_")
			add_child_autofree(bend)
			out.append(bend)
	return out


# Sampled vertices in game px: the pose fitted to its stage's game radius (poses.json "model_radius").
func _game_px(bend: Bend, every: int) -> PackedVector2Array:
	var pose: String = String(bend.name).substr(String(bend.name).find("_") + 1)
	var fit: float = float(BendWeights.pose_entry("puff", pose).get("model_radius", 30.0)) / bend.radius
	var out := PackedVector2Array()
	for p: Vector2 in BendMirror.points(bend, every):
		out.append(p * fit)
	return out
