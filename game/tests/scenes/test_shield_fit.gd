extends GutTest
## The Bubble Shield fits snugly round Puff (the developer: a puffed-up Puff's spikes poked out, then the fitted bubble
## was far too big): no spike of any drawing he shows (small, the puff-up and boost strips, FEVER, the speed teardrop)
## ever crosses the rim's outer outline as painted, though it may sit in the translucent tube; the bubble runs ahead of
## him as he swells; in Mega a cap keeps it round his body (the cap wins) and it is lighter; and the bubble wraps him,
## its back half drawn under him.

const RIG := preload("res://scenes/actors/puff/puff_rig.tscn")
const TuningScript := preload("res://autoload/tuning.gd")
const STEP := 1.0 / 60.0
## The rim's tube starts at this alpha (art/sprites/shield_fit.py RIM_ALPHA).
const RIM_ALPHA := 96.0 / 255.0
const CHECK_EVERY := 5

var _data: TuningData = TuningScript.load_all()
var _images: Dictionary = {}


func _shielded() -> Array:
	var model := PuffModel.new(_data, false)
	var rig: PuffRig = RIG.instantiate()
	add_child_autofree(rig)
	rig.start(model)
	model.take_shield()
	return [model, rig]


# Steps the run: `puff` and `fever` per frame from callables of the time, `mega_at` starts Mega (keeping its meter),
# checking the spikes every few frames; returns what it saw.
func _play(made: Array, seconds: float, puff: Callable, fever: bool = false, mega_at: float = INF,
		feel: float = 0.0) -> Dictionary:
	var model: PuffModel = made[0]
	var rig: PuffRig = made[1]
	var seen: Dictionary = {"worst": -INF, "poses": {}, "over_cap": -INF, "tallest": 0.0}
	for i: int in roundi(seconds / STEP):
		var t: float = i * STEP
		if fever:
			model.flow.level = _data.whole("puff.flow.fever_level")
			model.flow.fever = _data.num("puff.flow.fever_s")
		if i == roundi(mega_at / STEP):
			model.start_mega()
		if t > mega_at:
			model.mega.meter = maxf(model.mega.meter, 40.0)
		model.step(false, puff.call(t), STEP)
		model.oxygen.level = model.oxygen.capacity
		for event: Dictionary in model.drain_events():
			rig.react(event)
		rig.speed_feel = feel
		rig.show_puff(model, false, STEP)
		seen["poses"][rig.pose.rstrip("0123456789")] = true
		if i > roundi(0.5 / STEP) and i % CHECK_EVERY == 0:
			seen["worst"] = maxf(seen["worst"], _crossing(rig))
		if rig.motion.mega >= 0.99:
			var fit: ShieldFit = rig.shield().fit()
			var cfg: Dictionary = _data.table("puff_rig")["shield"]["fit"]
			var cap: float = minf(float(cfg["mega_cap_r"]) * fit.reach, float(cfg["mega_cap_px"]))
			seen["over_cap"] = maxf(seen["over_cap"], fit.size - cap)
			seen["tallest"] = maxf(seen["tallest"], _drawn_height(rig))
	return seen


# How far the worst spike reaches past the rim's outer outline, in bubble-art px (0 or less: every spike inside). Each
# drawing Puff shows at least half is checked at its measured reach against the painted rim's own alpha, along the ray
# from the bubble's middle.
func _crossing(rig: PuffRig) -> float:
	var worst: float = -1.0
	for bubble: ArtSprite in rig.shield().sprites():
		if not bubble.visible or bubble.modulate.a < 0.3:
			continue
		var image: Image = _image(bubble.texture)
		var to_art: Transform2D = bubble.get_global_transform().affine_inverse()
		var middle: Vector2 = bubble.transform.affine_inverse() * Vector2.ZERO - bubble.offset
		for i: int in rig.poses.sprites.size():
			var pose: Node2D = rig.poses.sprites[i]
			if not pose.visible or pose.modulate.a < 0.5:
				continue
			var points: PackedVector2Array = ShieldFit.reach_points(rig.poses.texture(i), 0.0)
			assert_false(points.is_empty(), "%s was never measured: run art/sprites/shield_fit.py" % rig.poses.names[i])
			for p: Vector2 in points:
				worst = maxf(worst, _past_rim(image, middle, to_art * (pose.get_global_transform() * p) - bubble.offset))
	return worst


# How far `tip` (art px) is past the outer edge of the first rim paint on the way out from `middle`, or -1 when it is
# inside it (or the ray meets no rim: the teardrop's open back).
func _past_rim(image: Image, middle: Vector2, tip: Vector2) -> float:
	var length: float = middle.distance_to(tip)
	var way: Vector2 = (tip - middle) / maxf(length, 0.001)
	var r: float = 0.0
	var edge: float = -1.0
	while true:
		var at: Vector2i = Vector2i(middle + way * r)
		if at.x < 0 or at.y < 0 or at.x >= image.get_width() or at.y >= image.get_height():
			break
		if image.get_pixelv(at).a >= RIM_ALPHA:
			edge = r
		elif edge >= 0.0 and r - edge > 3.0:
			break
		r += 1.0
	return length - edge if edge >= 0.0 and length > edge + 1.0 else -1.0


# The bubble's drawn height on screen (logic px), every shown drawing of it together.
func _drawn_height(rig: PuffRig) -> float:
	var top: float = INF
	var bottom: float = -INF
	for bubble: ArtSprite in rig.shield().sprites():
		if not bubble.visible or bubble.modulate.a < 0.3:
			continue
		var size: Vector2 = bubble.texture.get_size()
		for corner: Vector2 in [Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)]:
			var y: float = (bubble.get_global_transform() * (bubble.offset + corner)).y
			top = minf(top, y)
			bottom = maxf(bottom, y)
	return bottom - top if bottom > top else 0.0


func _image(texture: Texture2D) -> Image:
	if not _images.has(texture.resource_path):
		_images[texture.resource_path] = texture.get_image()
	return _images[texture.resource_path]


func test_spikes_never_cross_the_rim_small_puffed_and_boosting() -> void:
	var seen: Dictionary = _play(_shielded(), 4.5, func(t: float) -> bool: return t > 1.0 and t < 2.8)
	assert_has(seen["poses"], "puffup_", "the puff-up strip never showed")
	assert_has(seen["poses"], "boost_", "the boost strip never showed")
	assert_lte(seen["worst"], 0.0, "a spike crossed the rim by %.1f px" % seen["worst"])


func test_spikes_never_cross_the_rim_in_fever() -> void:
	var seen: Dictionary = _play(_shielded(), 5.0, func(t: float) -> bool: return t > 1.0 and t < 2.8, true)
	for kind: String in ["fever_", "fever_puffup_", "fever_big_"]:
		assert_has(seen["poses"], kind, "FEVER never showed its %s drawings" % kind)
	assert_lte(seen["worst"], 0.0, "a spike crossed the rim by %.1f px" % seen["worst"])


# Mega's bubble stays round his body, slow and at speed: never past the cap, and the teardrop never taller than most
# of the 540 px screen.
func test_mega_keeps_the_bubble_round_his_body() -> void:
	for feel: float in [0.0, 1.0]:
		var seen: Dictionary = _play(_shielded(), 4.0, func(t: float) -> bool: return t > 1.0 and t < 2.0 or t > 3.0,
			false, 1.0, feel)
		assert_has(seen["poses"], "fierce_", "Mega's fierce Puff never showed")
		assert_has(seen["poses"], "charge_", "Mega's charging Puff never showed")
		assert_lte(seen["over_cap"], 0.01, "Mega's bubble went past its cap by %.1f px" % seen["over_cap"])
		assert_between(seen["tallest"], 1.0, 540.0 * 0.8, "Mega's bubble should stay round his body, not fill the screen")


func test_spikes_never_cross_the_teardrop_at_speed() -> void:
	var seen: Dictionary = _play(_shielded(), 4.0, func(t: float) -> bool: return t > 1.0 and t < 2.8, false, INF, 1.0)
	assert_lte(seen["worst"], 0.0, "a spike crossed the teardrop's rim by %.1f px" % seen["worst"])


# Swelling, the bubble runs ahead of his spikes (more room than at rest), and it never closes in past the floor.
func test_the_bubble_leads_on_inflate() -> void:
	var made: Array = _shielded()
	var model: PuffModel = made[0]
	var rig: PuffRig = made[1]
	var fit: Dictionary = _data.table("puff_rig")["shield"]["fit"]
	_play(made, 1.0, func(_t: float) -> bool: return false)
	var rest: float = rig.shield().fit().size / rig.shield().fit().need
	assert_almost_eq(rest, 1.0 + float(fit["gap"]), 0.03, "at rest the gap should be the data's")
	var most: float = 0.0
	for i: int in roundi(1.0 / STEP):
		model.step(false, true, STEP)
		model.oxygen.level = model.oxygen.capacity
		model.drain_events()
		rig.show_puff(model, false, STEP)
		var room: float = rig.shield().fit().size / rig.shield().fit().need
		assert_gte(room, 1.0 + float(fit["floor_gap"]) - 0.001, "the bubble closed in on him at frame %d" % i)
		if rig.motion.a < 0.9:
			most = maxf(most, room)
	assert_gt(most, rest + 0.03, "the bubble should run ahead of him while he swells")


# Mega's bubble is lighter: a fainter ring and fewer, fainter rim bubbles; the teardrop still takes over at speed.
func test_mega_is_lighter() -> void:
	var calm: Array = _shielded()
	_play(calm, 1.5, func(_t: float) -> bool: return false)
	var mega: Array = _shielded()
	_play(mega, 2.5, func(_t: float) -> bool: return false, false, 0.5)
	var cfg: Dictionary = _data.table("puff_rig")["shield"]
	var ring_calm: float = ((calm[1] as PuffRig).shield().sprites()[0] as CanvasItem).modulate.a
	var ring_mega: float = ((mega[1] as PuffRig).shield().sprites()[0] as CanvasItem).modulate.a
	assert_almost_eq(ring_calm, float(cfg["alpha"]), 0.01)
	assert_almost_eq(ring_mega, float(cfg["mega"]["alpha"]), 0.01, "Mega's ring should be lighter")
	var rim_calm: Array = _rim_alphas(calm[1])
	var rim_mega: Array = _rim_alphas(mega[1])
	assert_lte(rim_mega.size(), int(cfg["mega"]["rim_count"]), "Mega should show fewer rim bubbles")
	assert_lt(rim_mega.size(), rim_calm.size())
	assert_lt(rim_mega.max(), rim_calm.max(), "Mega's rim bubbles should be fainter")
	var made: Array = mega
	_play(made, 2.0, func(_t: float) -> bool: return false, false, INF, 1.0)
	assert_true((made[1] as PuffRig).shield().speed_look().teardrop.visible, "Mega at speed should show the teardrop")


# The bubble wraps him: each shown drawing's twin shows behind Puff (drawn before him), the same art in the same place.
func test_the_back_half_is_drawn_under_him() -> void:
	var made: Array = _shielded()
	var rig: PuffRig = made[1]
	_play(made, 1.0, func(_t: float) -> bool: return false)
	var back: Node = rig.get_node(^"ShieldBack")
	assert_lt(back.get_index(), rig.get_node(^"Squash").get_index(), "the back half should be drawn before Puff")
	var drawings: Array[Node] = []
	drawings.append_array(rig.shield().sprites())
	drawings.append_array(rig.shield().rim().get_children())
	var twins: int = 0
	for front: Node in drawings:
		var twin: Sprite2D = rig.shield().depth().back_of(front as Sprite2D)
		assert_not_null(twin, "%s has no back half" % front)
		assert_true(back.is_ancestor_of(twin))
		assert_eq(twin.visible, (front as Sprite2D).visible)
		if twin.visible:
			twins += 1
			assert_eq(twin.texture, (front as Sprite2D).texture)
			assert_eq(twin.get_global_transform(), (front as Sprite2D).get_global_transform())
	assert_gt(twins, 1, "the ring and its rim bubbles should all have back halves showing")


func _rim_alphas(rig: PuffRig) -> Array:
	var out: Array = []
	for sprite: Node in rig.shield().rim().get_children():
		if (sprite as CanvasItem).visible:
			out.append((sprite as CanvasItem).modulate.a)
	return out
