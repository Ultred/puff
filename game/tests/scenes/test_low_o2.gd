extends GutTest
## Low O2 is clearly warned (RULES fairness): Puff himself gasps (his face changes behind a blink, he pales and puffs
## gasp bubbles) and the screen's edges pulse red, while he keeps his own body; spiral eyes are for death only.

const RIG := preload("res://scenes/actors/puff/puff_rig.tscn")
const TuningScript := preload("res://autoload/tuning.gd")
const STEP := 1.0 / 60.0


func test_puff_gasps_while_o2_is_low() -> void:
	var data: TuningData = TuningScript.load_all()
	var rig: PuffRig = RIG.instantiate()
	add_child_autofree(rig)
	# In the warm-up a hit costs O2 (hurt) instead of ending the run, the case that once showed spiral eyes.
	var model := PuffModel.new(data, true)
	rig.start(model)
	var calm: Color = rig.get_node("Squash").modulate
	var cues: int = 0
	var face_shown: bool = false
	var body: PuffBody = PuffBody.new(data.table("puff_rig"))
	for i: int in roundi(4.0 / STEP):
		model.oxygen.level = model.oxygen.capacity * data.num("theme.hud.low_o2") * 0.5
		model.step(false, false, STEP)
		if i == 60:
			model.hit()
		for event: Dictionary in model.drain_events():
			rig.react(event)
		rig.show_puff(model, false, STEP)
		cues += 1 if rig.cue() == "gasp" else 0
		face_shown = face_shown or _face_up(rig)
		assert_true(body.stages.has(rig.pose) or body.deflate.has(rig.pose), "gasping Puff showed %s" % rig.pose)
	assert_gt(rig.motion.gasp, 0.9, "Puff never took on the out-of-air look")
	assert_true(face_shown, "the gasping face never showed")
	assert_gt(cues, 1, "no gasp bubbles in 4 s")
	var pale: Color = rig.get_node("Squash").modulate
	assert_lt(pale.r / pale.b, calm.r / calm.b, "Puff should look paler and cooler while gasping")


func test_the_screen_edges_pulse_red() -> void:
	var alarm := AlarmVignette.new()
	add_child_autofree(alarm)
	assert_false(alarm.visible, "the alarm shows before O2 is low")
	alarm.set_active(true)
	for _i: int in 90:
		alarm._process(STEP)
	assert_almost_eq(alarm.level(), 1.0, 0.001, "the alarm never came fully on")
	assert_true(alarm.visible)
	alarm.set_active(false)
	for _i: int in 60:
		alarm._process(STEP)
	assert_false(alarm.visible, "the alarm stayed after O2 recovered")


func _face_up(rig: PuffRig) -> bool:
	var lead: Node = rig.poses.sprites[rig.poses.index(rig.pose)]
	var face: Node2D = lead.get_node_or_null(^"Face")
	return face != null and face.visible
