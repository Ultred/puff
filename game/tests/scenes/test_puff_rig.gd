extends GutTest
## Puff's rig: it never pops (the pop test, tools/pop_probe.gd), and the cut poses cover every size stage.

const Probe := preload("res://tools/pop_probe.gd")
const TuningScript := preload("res://autoload/tuning.gd")


func test_no_part_jumps_between_frames() -> void:
	var probe: RefCounted = Probe.new()
	var flags: Array[String] = probe.call("run", self)
	assert_eq(flags.size(), 0, "parts popped:\n" + "\n".join(flags.slice(0, 12)))
	var seen: Dictionary = probe.get("seen")
	for state: String in ["boost", "gulp", "hurt", "shield_saved", "fever_start", "mega_start", "faint"]:
		assert_has(seen, state, "the pop test never went through %s" % state)


func test_the_cut_has_every_size_stage() -> void:
	var cfg: Dictionary = TuningScript.load_all().table("puff_rig")
	var holder := Node2D.new()
	add_child_autofree(holder)
	var poses := PuffPoses.new()
	poses.build(holder, PosePicker.wanted(cfg), Color.WHITE, Color.BLACK)
	assert_eq(poses.is_placeholder, not FileAccess.file_exists(PuffPoses.PATH), "placeholders only until the cut lands")
	for stage: Array in cfg["poses"]["stages"]:
		assert_true(poses.has(String(stage[0])), "poses.json has no %s pose for Puff" % stage[0])
	for sprite: Sprite2D in poses.sprites:
		assert_not_null(sprite.texture, "pose %s has no picture" % sprite.name)
