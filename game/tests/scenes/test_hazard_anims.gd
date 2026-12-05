extends GutTest
## The hazards' cut animations: a frame loop plays at one scale on its registered pivots; the Chef's trap puts its
## teeth on the core's live gap edges and its cage reaches the surface and the floor; the net bows where Puff meets
## it and springs back; the jellyfish squashes on contact.

const Kit := preload("res://tests/core/hazards/hazard_kit.gd")
const DT: float = 1.0 / 60.0
const MIDDLE: float = 280.0


func _view(script: GDScript, hazard: Hazard) -> HazardView:
	var view: HazardView = script.new()
	add_child_autofree(view)
	view.setup(hazard, "views.hazards.%s." % hazard.kind, null)
	return view


func test_a_loop_plays_every_frame_at_one_scale_and_wraps() -> void:
	var player: FrameAnim = FrameAnim.of({"anim": "hazards.jelly_swim"}, Vector2(0.0, 170.0))
	autofree(player)
	var frames: Array = FrameAnim.anim("hazards.jelly_swim")["frames"]
	assert_true(player.loop and player.is_playing(), "the swim is a loop and starts playing")
	var scale_at_start: Vector2 = player.scale
	player.fps = 10.0
	for i: int in frames.size():
		assert_eq(player.at, i)
		assert_eq(player.offset, -Vector2(float(frames[i]["pivot"][0]), float(frames[i]["pivot"][1])))
		assert_eq(player.scale, scale_at_start, "every frame keeps the loop's one scale")
		player.advance(0.1)
	assert_eq(player.at, 0, "it wraps to the first frame")


func test_a_one_shot_stops_on_its_last_frame() -> void:
	var player: FrameAnim = FrameAnim.of({"anim": "hazards.clam_chomp", "fps": 10}, Vector2(100.0, 0.0))
	autofree(player)
	player.play()
	player.advance(5.0)
	assert_false(player.is_playing())
	assert_eq(player.at, player.count() - 1)


func test_the_traps_teeth_sit_on_the_live_gap_and_its_cage_reaches_surface_and_floor() -> void:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff(MIDDLE)
	var clam: GiantClam = Kit.place(field, &"clam", puff, 1100.0, {"cy": MIDDLE}) as GiantClam
	var view: HazardView = _view(GiantClamView, clam)
	var top: Sprite2D = view.get("_top")
	var bottom: Sprite2D = view.get("_bottom")
	var checked: int = 0
	var at_min: int = 0
	for _i: int in 200:
		Kit.glide(puff, field, DT, 345.0)
		view.call("_animate", DT)
		if clam.phase == Hazard.Phase.DONE:
			break
		at_min += 1 if clam.gap <= clam.min_gap else 0
		assert_true(bottom.visible, "the open jaws stay while the gap is open, even at its minimum")
		# A piece's hinge row (its teeth) is drawn at its position.
		assert_almost_eq(top.position.y, -clam.gap * 0.5, 0.01, "the top jaw's teeth on the gap's top edge")
		assert_almost_eq(bottom.position.y, clam.gap * 0.5, 0.01, "the bottom jaw's teeth on its bottom edge")
		checked += 1
	assert_gt(checked, 30, "the jaws were followed while the gap closed")
	assert_gt(at_min, 5, "and while it sat at its minimum, never drawn shut")
	var cap: Sprite2D = view.get("_cap")
	var foot: Sprite2D = view.get("_foot")
	assert_almost_eq(cap.position.y, clam.surface_y - clam.y + view.look("cap_dip_px"), 0.01)
	assert_almost_eq(foot.position.y, clam.floor_y - clam.y + view.look("foot_sink_px"), 0.01)


func test_the_top_jaw_drops_through_every_closing_drawing_as_the_gap_shrinks() -> void:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff(MIDDLE)
	var clam: GiantClam = Kit.place(field, &"clam", puff, 1100.0, {"cy": MIDDLE}) as GiantClam
	var view: HazardView = _view(GiantClamView, clam)
	var tops: Array[Sprite2D] = view.get("_tops")
	var seen: Dictionary = {}
	while clam.gap > clam.min_gap:
		Kit.glide(puff, field, DT, 345.0)
		view.call("_animate", DT)
		for i: int in tops.size():
			if tops[i].visible and tops[i].modulate.a >= 1.0:
				seen[i] = true
	assert_eq(seen.size(), tops.size(), "every top-jaw drawing was the one shown at some gap")


func test_the_trap_snaps_shut_only_when_it_catches_puff_then_bounces_then_holds() -> void:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff(MIDDLE)
	Kit.set_size(puff, 1.0)
	var clam: GiantClam = Kit.place(field, &"clam", puff, 1100.0, {"cy": MIDDLE}) as GiantClam
	var view: HazardView = _view(GiantClamView, clam)
	var snaps: Array[Sprite2D] = view.get("_snaps")
	while not clam.smashed:
		Kit.glide(puff, field, DT, 345.0)
	view.call("_animate", DT)
	assert_false((view.get("_top") as Sprite2D).visible, "the open jaws give way to the closing drawings")
	var approach: Array[Sprite2D] = view.get("_approach")
	assert_true(approach[0].visible, "the in-betweens with the teeth overlapping play first")
	for _i: int in ceili(view.look("approach_s") * approach.size() / DT) + 1:
		view.call("_animate", DT)
	assert_true(snaps[0].visible, "then the snapped pair")
	var seen_bounce: bool = false
	for _i: int in 60:
		view.call("_animate", DT)
		seen_bounce = seen_bounce or snaps[1].visible
	assert_true(seen_bounce, "the bounce plays")
	assert_true(snaps[0].visible and not snaps[1].visible, "then it holds shut")
	assert_eq(snaps[0].position.y, 0.0, "the bite is on the gap's middle")


func test_the_net_bows_away_from_puff_and_springs_back() -> void:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff(MIDDLE)
	var net: FishingNet = Kit.place(field, &"net", puff, 300.0, {"variant": "full"}) as FishingNet
	var view: FishingNetView = _view(FishingNetView, net) as FishingNetView
	view.call("_animate", DT)
	assert_eq(view.bowed(), 0.0, "still before Puff meets it")
	net.touched = true
	net.touch_y = MIDDLE
	var peak: float = 0.0
	for _i: int in 30:
		view.call("_animate", DT)
		peak = maxf(peak, view.bowed())
	assert_gt(peak, view.look("bow.push_px") * 0.6, "it bows away from Puff (his way, to the right)")
	for _i: int in 240:
		view.call("_animate", DT)
	assert_almost_eq(view.bowed(), 0.0, 0.3, "and springs back")


func test_the_nets_mesh_is_whole_tiles_between_its_top_and_bottom() -> void:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff(MIDDLE)
	var net: FishingNet = Kit.place(field, &"net", puff, 300.0, {"variant": "full"}) as FishingNet
	var view: HazardView = _view(FishingNetView, net)
	view.call("_animate", DT)
	var mesh: TileColumn = view.get("_mesh")
	var top: Sprite2D = view.get("_top")
	var bottom: Sprite2D = view.get("_bottom")
	var band: float = bottom.position.y + view.look("overlap_px") * 2.0 - top.position.y
	var copies: float = band / mesh.period()
	assert_almost_eq(copies, roundf(copies), 0.001, "a whole number of tiles fills the mesh")
	assert_almost_eq(mesh.stretch, 1.0, 0.25, "squeezed only a little to fit")


func test_a_jellyfish_squashes_when_puff_meets_it() -> void:
	var field: HazardField = Kit.field()
	var puff: PuffModel = Kit.puff(MIDDLE)
	var jelly: Jellyfish = Kit.place(field, &"jelly", puff, 300.0, {"y": 200.0}) as Jellyfish
	var view: HazardView = _view(JellyfishView, jelly)
	view.call("_animate", DT)
	assert_eq(view.squash(), Vector2.ONE)
	jelly.touched = true
	var flattest: float = 1.0
	for _i: int in 20:
		view.call("_animate", DT)
		(view.get("_squash") as Spring).step(DT)
		flattest = minf(flattest, view.squash().y)
	assert_lt(flattest, 0.9, "it squashes flat on contact")
