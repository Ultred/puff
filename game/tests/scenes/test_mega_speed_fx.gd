extends GutTest
## Giant Puff's speed look (the developer: the water trail fought the shield): in Mega no water trail shows, a faint
## bow wave rides in front of his nose with streaks rushing past, and with a shield on only the shield's bow wave
## shows, never two.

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


# Each frame: the bow waves on screen (the shield's and the held one) and whether a water trail showed.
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
		var count: int = 1 if rig.shield().speed_look().bow.visible else 0
		for sprite: Sprite2D in _shown(made):
			assert_false(sprite.texture.resource_path.contains("water"), "a water trail showed in Mega")
			if sprite.texture.resource_path.contains("shield_bow"):
				count += 1
				assert_lte(sprite.modulate.a, 0.3, "Mega's own bow wave should stay faint")
		bows.append(count)
	return bows


func _shown(made: Array) -> Array[Sprite2D]:
	var out: Array[Sprite2D] = []
	for holder: Node in [made[2], made[3]]:
		for node: Node in holder.get_children():
			if node is Sprite2D and (node as Sprite2D).visible:
				out.append(node)
	return out


func test_mega_shows_a_faint_bow_wave_and_no_water_trail() -> void:
	var bows: Array[int] = _run(_mega(false), 1.5)
	assert_eq(bows.max(), 1, "two bow waves at once")
	assert_eq(bows[-1], 1, "no bow wave in front of giant Puff")


func test_with_a_shield_only_one_bow_wave_shows() -> void:
	var made: Array = _mega(true)
	var bows: Array[int] = _run(made, 2.0)
	assert_eq(bows.max(), 1, "two bow waves at once")
	assert_true((made[1] as PuffRig).shield().speed_look().bow.visible, "the shield's bow wave should be the one")
