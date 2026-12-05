extends GutTest
## Giant Puff's speed look (the developer: the water trail fought the shield, and a bow wave on the shield read as a
## piece resting on top of it): in Mega no water trail, a faint bow wave rides in front of his nose with streaks rushing
## past, and with a shield on no bow wave drawing shows at all (the shield shows its speed on its own rim).

const RIG := preload("res://scenes/actors/puff/puff_rig.tscn")
const TuningScript := preload("res://autoload/tuning.gd")
const STEP := 1.0 / 60.0

var _data: TuningData = TuningScript.load_all()


func _mega(shielded: bool) -> Array:
	var model := PuffModel.new(_data, false)
	var rig: PuffRig = RIG.instantiate()
	add_child_autofree(rig)
	rig.start(model)
	var back := Node2D.new()
	add_child_autofree(back)
	var fx := FxSpawner.new()
	add_child_autofree(fx)
	fx.setup(rig, back)
	if shielded:
		model.take_shield()
	model.start_mega()
	return [model, rig, fx, back]


# Each frame: the bow waves on screen, with no water trail ever.
func _run(made: Array, seconds: float) -> Array[int]:
	var model: PuffModel = made[0]
	var rig: PuffRig = made[1]
	var fx: FxSpawner = made[2]
	var bows: Array[int] = []
	for _i: int in roundi(seconds / STEP):
		model.step(false, false, STEP)
		model.oxygen.level = model.oxygen.capacity
		for event: Dictionary in model.drain_events():
			rig.react(event)
		rig.speed_feel = 1.0
		rig.show_puff(model, false, STEP)
		fx.show_at(0.0, STEP)
		var count: int = 0
		for sprite: Sprite2D in _shown(made):
			assert_false(sprite.texture.resource_path.contains("water"), "a water trail showed in Mega")
			if sprite.texture.resource_path.contains("bow"):
				count += 1
				assert_lte(sprite.modulate.a, 0.3, "Mega's own bow wave should stay faint")
		bows.append(count)
	return bows


# Every drawing on show in the fx layers and the rig (the shield's halves included).
func _shown(made: Array) -> Array[Sprite2D]:
	var out: Array[Sprite2D] = []
	for holder: Node in [made[1], made[2], made[3]]:
		for node: Node in holder.find_children("*", "Sprite2D", true, false):
			if (node as Sprite2D).visible and (node as Sprite2D).texture != null:
				out.append(node)
	return out


func test_mega_shows_a_faint_bow_wave_streaks_and_no_water_trail() -> void:
	var made: Array = _mega(false)
	var bows: Array[int] = _run(made, 1.5)
	assert_eq(bows.max(), 1, "more than one bow wave at once")
	assert_eq(bows[-1], 1, "no bow wave in front of giant Puff")
	var streaks: Array[Sprite2D] = _shown(made).filter(
		func(s: Sprite2D) -> bool: return s.texture.resource_path.contains("streak"))
	assert_gt(streaks.size(), 0, "Mega's faint streaks should still rush past")


func test_with_a_shield_no_bow_wave_drawing_ever_shows() -> void:
	var made: Array = _mega(true)
	var bows: Array[int] = _run(made, 2.0)
	assert_eq(bows.max(), 0, "a bow wave drawing showed with the shield up")
	assert_gt((made[1] as PuffRig).shield().speed_look().rush.amount, 0.9, "the shield should show its speed itself")
