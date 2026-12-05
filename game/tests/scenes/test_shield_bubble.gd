extends GutTest
## The Bubble Shield's bubble (RULES: it saves one hit; the warm-up takes hits before it; a second one doesn't stack):
## the hit it takes plays the break once and leaves Puff alive; a hit it doesn't take only wobbles it; a second
## shield brightens the one bubble; Mega leaves it on and it grows with him; it follows his size without a pop; it
## fades quietly when the run ends; a new run clears it; it only moves when the rig steps (a pause freezes it); its rim
## bubbles glide smoothly and now and then one floats away; speed turns it into the teardrop through every in-between
## drawing in order and back with no pop.

const RIG := preload("res://scenes/actors/puff/puff_rig.tscn")
const TuningScript := preload("res://autoload/tuning.gd")
const STEP := 1.0 / 60.0

var _data: TuningData = TuningScript.load_all()


func _rig(model: PuffModel) -> PuffRig:
	var rig: PuffRig = RIG.instantiate()
	add_child_autofree(rig)
	rig.start(model)
	return rig


func _run(rig: PuffRig, model: PuffModel, seconds: float, puff: bool = false) -> void:
	for _i: int in roundi(seconds / STEP):
		model.step(false, puff, STEP)
		model.oxygen.level = maxf(model.oxygen.level, model.oxygen.capacity * 0.5) if not model.is_over else 0.0
		for event: Dictionary in model.drain_events():
			rig.react(event)
		rig.show_puff(model, false, STEP)


func _shown(rig: PuffRig) -> int:
	return rig.shield().sprites().filter(func(n: Node) -> bool: return (n as CanvasItem).visible).size()


func _shielded(warm_up: bool) -> Array:
	var model := PuffModel.new(_data, warm_up)
	var rig: PuffRig = _rig(model)
	model.take_shield()
	_run(rig, model, 1.0)
	return [model, rig]


func test_the_hit_it_takes_breaks_it_once_and_puff_lives() -> void:
	var made: Array = _shielded(false)
	var model: PuffModel = made[0]
	var rig: PuffRig = made[1]
	assert_eq(_shown(rig), 1, "one bubble should show while shielded")
	assert_false(model.hit(), "the shield takes the hit")
	var frames: Dictionary = {}
	var hit_seen: bool = false
	for _i: int in roundi(1.0 / STEP):
		for event: Dictionary in model.drain_events():
			rig.react(event)
		model.step(false, false, STEP)
		rig.show_puff(model, false, STEP)
		hit_seen = hit_seen or rig.shield().phase == ShieldBubble.Phase.HIT
		if rig.shield().break_at >= 0:
			frames[rig.shield().break_at] = true
	assert_true(hit_seen, "the hit squash never showed")
	assert_eq(frames.size(), FrameAnim.anim("vfx.shield_break")["frames"].size(), "the break skipped drawings")
	assert_eq(rig.shield().phase, ShieldBubble.Phase.GONE, "the bubble is still there after its break")
	assert_eq(_shown(rig), 0)
	assert_false(model.is_over, "Puff should survive the hit the shield took")


func test_a_warm_up_hit_only_wobbles_it() -> void:
	var made: Array = _shielded(true)
	var model: PuffModel = made[0]
	var rig: PuffRig = made[1]
	model.hit()
	_run(rig, model, 1.0)
	assert_true(model.has_shield, "the warm-up takes the hit before the shield")
	assert_eq(rig.shield().breaks, 0, "the bubble broke on a hit it didn't take")
	assert_eq(rig.shield().phase, ShieldBubble.Phase.WORN)


func test_a_second_shield_brightens_the_one_bubble() -> void:
	var made: Array = _shielded(false)
	var model: PuffModel = made[0]
	var rig: PuffRig = made[1]
	model.take_shield()
	var brightest: float = 0.0
	for _i: int in 20:
		_run(rig, model, STEP)
		for sprite: Node in rig.shield().sprites():
			if (sprite as CanvasItem).visible:
				brightest = maxf(brightest, (sprite as CanvasItem).modulate.r)
	assert_gt(brightest, 1.1, "a second shield should flash the bubble")
	assert_eq(_shown(rig), 1, "a second shield drew a second bubble")
	assert_false(model.hit())
	assert_true(model.hit(), "two shields don't stack: the second hit ends the run")


func test_mega_keeps_it_and_it_grows_with_him() -> void:
	var made: Array = _shielded(false)
	var model: PuffModel = made[0]
	var rig: PuffRig = made[1]
	var before: float = _bubble_width(rig)
	model.start_mega()
	_run(rig, model, 1.0, true)
	assert_false(model.hit(), "Mega smashes through")
	assert_true(model.has_shield, "Mega used the shield up")
	_run(rig, model, 0.2, true)
	assert_eq(rig.shield().breaks, 0)
	assert_gt(_bubble_width(rig), before * 1.5, "the bubble should grow with the giant Puff")


func test_it_follows_his_size_without_a_pop() -> void:
	var made: Array = _shielded(false)
	var model: PuffModel = made[0]
	var rig: PuffRig = made[1]
	var last: float = _bubble_width(rig)
	# A full puff-up, then let go into the boost's deflate.
	for i: int in roundi(3.0 / STEP):
		model.step(false, i < roundi(1.5 / STEP), STEP)
		for event: Dictionary in model.drain_events():
			rig.react(event)
		rig.show_puff(model, false, STEP)
		var now: float = _bubble_width(rig)
		assert_lt(absf(now - last) / last, 0.08, "the bubble jumped %.1f -> %.1f at frame %d" % [last, now, i])
		last = now


func test_a_second_hit_during_the_break_ends_the_run_without_replaying_it() -> void:
	var made: Array = _shielded(false)
	var model: PuffModel = made[0]
	var rig: PuffRig = made[1]
	model.hit()
	_run(rig, model, 0.15)
	assert_true(model.hit(), "the shield is already gone")
	_run(rig, model, 0.1)
	assert_eq(rig.shield().breaks, 1, "the break played again")


func test_the_run_ending_fades_it_without_a_break() -> void:
	var made: Array = _shielded(false)
	var model: PuffModel = made[0]
	var rig: PuffRig = made[1]
	model.oxygen.level = 0.0
	# Puff gasps at empty for puff.oxygen.gasp_s before he faints.
	for _i: int in roundi(4.0 / STEP):
		model.step(false, false, STEP)
		for event: Dictionary in model.drain_events():
			rig.react(event)
		rig.show_puff(model, false, STEP)
	assert_true(model.is_over, "out of air should end the run, shield or not")
	assert_eq(rig.shield().breaks, 0, "fainting broke the bubble")
	assert_eq(_shown(rig), 0, "the bubble stayed after the run ended")


func test_a_new_run_clears_a_half_played_break() -> void:
	var made: Array = _shielded(false)
	var model: PuffModel = made[0]
	var rig: PuffRig = made[1]
	model.hit()
	_run(rig, model, 0.2)
	assert_gte(rig.shield().break_at, 0, "the break should be playing")
	rig.start(PuffModel.new(_data, false))
	assert_eq(_shown(rig), 0, "a bubble was left over from the last run")
	assert_eq(rig.shield().break_at, -1)


func test_it_holds_still_while_the_rig_does_not_step() -> void:
	var made: Array = _shielded(false)
	var model: PuffModel = made[0]
	var rig: PuffRig = made[1]
	model.hit()
	_run(rig, model, 0.2)
	var at: int = rig.shield().break_at
	var shown: Transform2D = _visible_sprite(rig).get_transform() * _visible_sprite(rig).get_parent().get_transform()
	for _i: int in 30:
		rig.show_puff(model, false, 0.0)
	assert_eq(rig.shield().break_at, at, "the break moved on while paused")
	var now: Transform2D = _visible_sprite(rig).get_transform() * _visible_sprite(rig).get_parent().get_transform()
	assert_eq(now, shown, "the bubble moved while paused")


func _visible_sprite(rig: PuffRig) -> Node2D:
	for sprite: Node in rig.shield().sprites():
		if (sprite as CanvasItem).visible:
			return sprite
	return null


func _bubble_width(rig: PuffRig) -> float:
	var sprite: Sprite2D = _visible_sprite(rig) as Sprite2D
	return sprite.texture.get_width() * absf(sprite.scale.x)


# A living soap bubble: it breathes and trails Puff's swimming enough to see, never jumps between two frames, and now
# and then a rim bubble lets go and floats away.
func test_it_lives_without_jitter() -> void:
	var made: Array = _shielded(false)
	var model: PuffModel = made[0]
	var rig: PuffRig = made[1]
	var last: Transform2D = _shown_transform(rig)
	var low: float = INF
	var high: float = 0.0
	for i: int in roundi(8.0 / STEP):
		var swim: bool = fmod(i * STEP, 0.9) < 0.4
		model.step(swim, false, STEP)
		model.oxygen.level = model.oxygen.capacity
		model.drain_events()
		rig.show_puff(model, swim, STEP)
		var now: Transform2D = _shown_transform(rig)
		var r: float = now.get_scale().x
		assert_lt(absf(r / last.get_scale().x - 1.0), 0.03, "the bubble jumped at frame %d" % i)
		low = minf(low, r)
		high = maxf(high, r)
		last = now
	assert_gt(high / low, 1.03, "the bubble never moved: it should breathe and trail Puff")
	assert_gt(rig.shield().rim().drifts, 0, "no rim bubble floated away in 8 s")


func _shown_transform(rig: PuffRig) -> Transform2D:
	var sprite: Node2D = _visible_sprite(rig)
	return sprite.get_parent().get_transform() * sprite.get_transform()


# The rim bubbles glide round continuously: each moves every frame, never by a jump, and all show while calm.
func test_rim_bubbles_glide_without_jumps() -> void:
	var made: Array = _shielded(false)
	var model: PuffModel = made[0]
	var rig: PuffRig = made[1]
	var last: Array[Vector2] = _rim_points(rig)
	assert_eq(last.size(), int(_data.table("puff_rig")["shield"]["rim"]["count"]), "every rim bubble should show")
	var size: float = rig.shield().fit().size
	for i: int in roundi(2.0 / STEP):
		_run(rig, model, STEP)
		var now: Array[Vector2] = _rim_points(rig)
		if now.size() != last.size():
			last = now
			continue
		var moved: float = 0.0
		for k: int in now.size():
			var step: float = now[k].distance_to(last[k])
			assert_lt(step, size * 0.08, "a rim bubble jumped at frame %d" % i)
			moved = maxf(moved, step)
		assert_gt(moved, 0.0, "the rim bubbles stood still at frame %d" % i)
		last = now


# As the speed feel rises the ring hands over to the teardrop (rim bubbles fading with it) and back, never popping.
func test_speed_blends_into_the_teardrop_and_back() -> void:
	var made: Array = _shielded(false)
	var model: PuffModel = made[0]
	var rig: PuffRig = made[1]
	var shield: ShieldBubble = rig.shield()
	var ring: CanvasItem = shield.sprites()[0]
	var tear: CanvasItem = shield.sprites()[1]
	var last: float = shield.speed_blend
	for i: int in roundi(3.0 / STEP):
		rig.speed_feel = 1.0 if i < roundi(1.5 / STEP) else 0.0
		_run(rig, model, STEP)
		assert_lt(absf(shield.speed_blend - last), 0.06, "the teardrop popped in at frame %d" % i)
		last = shield.speed_blend
		if i == roundi(1.4 / STEP):
			assert_almost_eq(shield.speed_blend, 1.0, 0.01, "full speed should show the teardrop")
			assert_true(tear.visible, "the teardrop is hidden at speed")
			assert_false(ring.visible, "the ring still shows at full speed")
			assert_eq(_rim_points(rig).size(), 0, "rim bubbles should fade out at speed")
	assert_almost_eq(shield.speed_blend, 0.0, 0.01, "slowing down should bring the ring back")
	assert_true(ring.visible)
	assert_false(tear.visible)


# Speeding up shows ring, each in-between drawing in turn, then the teardrop; slowing down plays them back in reverse.
func test_the_in_betweens_play_in_order_both_ways() -> void:
	var made: Array = _shielded(false)
	var model: PuffModel = made[0]
	var rig: PuffRig = made[1]
	var look: ShieldSpeedLook = rig.shield().speed_look()
	var count: int = FrameAnim.anim("vfx.shield_to_speed")["frames"].size()
	for way: float in [1.0, 0.0]:
		var seen: Array[int] = [_drawn_layer(look)]
		for i: int in roundi(2.0 / STEP):
			rig.speed_feel = way
			_run(rig, model, STEP)
			var now: int = _drawn_layer(look)
			assert_lte(absi(now - seen[-1]), 1, "a drawing was skipped at frame %d" % i)
			if now != seen[-1]:
				seen.append(now)
		var want: Array[int] = []
		for k: int in range(-1, count + 1):
			want.append(k)
		if way == 0.0:
			want.reverse()
		assert_eq(seen, want, "the drawings should play in order")


# The bow wave stays off while calm and partway through the change, and eases in near full speed without a pop.
func test_the_bow_wave_only_shows_at_speed_and_eases_in() -> void:
	var made: Array = _shielded(false)
	var model: PuffModel = made[0]
	var rig: PuffRig = made[1]
	var bow: FrameAnim = rig.shield().speed_look().bow.anim
	assert_false(bow.visible, "a bow wave while calm")
	rig.speed_feel = 0.7
	_run(rig, model, 2.0)
	assert_false(bow.visible, "a bow wave at a brisk but not top speed")
	rig.speed_feel = 1.0
	var last: float = 0.0
	var top: float = 0.0
	for _i: int in roundi(4.0 / STEP):
		_run(rig, model, STEP)
		var alpha: float = bow.modulate.a if bow.visible else 0.0
		assert_lte(absf(alpha - last), 0.04, "the bow wave popped")
		last = alpha
		top = maxf(top, alpha)
	assert_true(bow.visible, "no bow wave at full speed")
	assert_gt(top, 0.15, "the bow wave should show")
	assert_lte(top, 0.45, "the bow wave should stay subtle")


func test_fever_shows_a_fainter_bow_wave_than_mega() -> void:
	var fever: Array = _shielded(false)
	fever[1].speed_feel = 0.75
	_run(fever[1], fever[0], 3.0)
	var mega: Array = _at_speed()
	var fever_amount: float = (fever[1] as PuffRig).shield().speed_look().bow.amount
	var mega_amount: float = (mega[1] as PuffRig).shield().speed_look().bow.amount
	assert_gt(fever_amount, 0.2, "FEVER should show a faint bow wave")
	assert_lt(fever_amount, mega_amount * 0.7, "FEVER's bow wave should be fainter than Mega's")


# Runs the rig `frames` steps, returning what the bow wave drew each step: "loop", "break<n>" or "none".
func _bow_frames(rig: PuffRig, model: PuffModel, frames: int) -> Array[String]:
	var bow: ShieldBow = rig.shield().speed_look().bow
	var out: Array[String] = []
	for _i: int in frames:
		_run(rig, model, STEP)
		if bow.broke.visible:
			out.append("break%d" % bow.broke.at)
		elif bow.anim.visible:
			out.append("loop")
		else:
			out.append("none")
	return out


func _at_speed() -> Array:
	var made: Array = _shielded(false)
	made[1].speed_feel = 1.0
	_run(made[1], made[0], 3.0)
	return made


# A sudden stop plays the break-up once, drawing by drawing, and the loop doesn't come back until it is done.
func test_a_sudden_stop_breaks_the_bow_wave_up_once_in_order() -> void:
	var made: Array = _at_speed()
	var rig: PuffRig = made[1]
	var bow: ShieldBow = rig.shield().speed_look().bow
	assert_true(bow.anim.visible, "no bow wave to break up")
	rig.speed_feel = 0.2
	var seen: Array[String] = _bow_frames(rig, made[0], roundi(1.0 / STEP))
	var order: Array[String] = []
	for state: String in seen:
		if order.is_empty() or order[-1] != state:
			order.append(state)
	var want: Array[String] = ["break0", "break1", "break2", "break3", "break4", "break5", "break6", "break7", "none"]
	assert_eq(order.slice(order.find("break0")), want, "the break-up should play in order, once, and leave nothing")
	assert_false(seen.has("loop"), "the loop played on after the stop")
	var run_s: float = float(bow.broke.count()) / 22.0
	assert_between(run_s, 0.3, 0.4, "the break-up should take about a third of a second")


# A gentle slow-down just fades the bow wave out, with no break-up.
func test_a_gentle_slow_down_only_fades_the_bow_wave() -> void:
	var made: Array = _at_speed()
	var rig: PuffRig = made[1]
	var seen: Array[String] = []
	for k: int in 60:
		rig.speed_feel = 1.0 - float(k) / 60.0
		seen.append_array(_bow_frames(rig, made[0], 1))
	for state: String in seen:
		assert_false(state.begins_with("break"), "a gentle slow-down broke the bow wave up")
	assert_eq(seen[-1], "none", "the bow wave should be gone")


# The shield breaking while the bow wave shows breaks it up with it, and nothing is left floating.
func test_a_shield_hit_at_speed_breaks_the_bow_wave_up_and_leaves_nothing() -> void:
	var made: Array = _at_speed()
	var model: PuffModel = made[0]
	var rig: PuffRig = made[1]
	var bow: ShieldBow = rig.shield().speed_look().bow
	assert_false(model.hit(), "the shield takes the hit")
	var seen: Array[String] = _bow_frames(rig, model, roundi(2.5 / STEP))
	assert_true(seen.has("break0"), "the bow wave should break up with the shield")
	assert_false(seen.has("break7") and seen.find("break7") < seen.find("break0"), "out of order")
	assert_eq(seen[-1], "none", "a bow wave was left floating")
	assert_eq(rig.shield().phase, ShieldBubble.Phase.GONE, "the shield should be gone")
	assert_false(bow.broke.visible or bow.anim.visible)


# A bump breaks it up too; the loop stays away while the break-up plays.
func test_a_bump_breaks_the_bow_wave_up_and_the_loop_waits() -> void:
	var made: Array = _at_speed()
	var rig: PuffRig = made[1]
	rig.shield().jiggle()
	var seen: Array[String] = _bow_frames(rig, made[0], roundi(0.3 / STEP))
	assert_false(seen.has("loop"), "the loop came back in the middle of the break-up")
	assert_true(seen.has("break0") or seen[0].begins_with("break"), "no break-up after a bump")


# Its inner edge keeps a little clear water between it and the teardrop's nose.
func test_the_bow_wave_stays_clear_of_the_teardrop() -> void:
	var made: Array = _shielded(false)
	var rig: PuffRig = made[1]
	rig.speed_feel = 1.0
	_run(rig, made[0], 3.0)
	var look: ShieldSpeedLook = rig.shield().speed_look()
	var bow: FrameAnim = look.bow.anim
	var nose: float = ShieldFit.edge_at(ShieldFit.rim("speed"), 0.0) * rig.shield().fit().size
	for _i: int in roundi(2.0 / STEP):
		_run(rig, made[0], STEP)
		assert_gt(bow.position.x, nose + 0.02 * rig.shield().fit().size, "the bow wave touched the teardrop's nose")


# No shield, no shield bow wave, even at full speed.
func test_no_shield_bow_wave_without_a_shield() -> void:
	var model := PuffModel.new(_data, false)
	var rig: PuffRig = _rig(model)
	rig.speed_feel = 1.0
	_run(rig, model, 3.0)
	assert_false(rig.shield().speed_look().bow.anim.visible, "a shield bow wave without a shield")


# The layer drawn strongest: the nearer neighbour.
func _drawn_layer(look: ShieldSpeedLook) -> int:
	return roundi(look.layer)


func _rim_points(rig: PuffRig) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for sprite: Node in rig.shield().rim().get_children():
		if (sprite as CanvasItem).visible:
			out.append((sprite as Node2D).position)
	return out
