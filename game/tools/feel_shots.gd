extends RefCounted
## The measuring half of tools/feel_test.gd: the rest-pixel check, a warm-up, frame cost over 5 loops, then one
## loop (plus the next loop's first frame) saved as build/feel/<prefix>a_NN.png, b_NN.png and ab_NN.png with
## frame-to-frame differences, the loop seam and pose swaps. Prints the numbers and writes them to results.txt.

const TuningScript := preload("res://autoload/tuning.gd")
const OUT := "../build/feel"
const WARM_LOOPS := 3
const PERF_LOOPS := 5

var _out: String = ProjectSettings.globalize_path("res://").path_join(OUT).simplify_path()
var _lines: PackedStringArray = []


func run(test: Node) -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	var loop: int = test.get(&"loop_frames")
	var prefix: String = test.get(&"prefix")
	if prefix.is_empty():
		await _rest_check(test)
	for _i: int in WARM_LOOPS * loop:
		await _tick(test)
	await _perf(test, loop)
	await _capture(test, loop, prefix)
	var file := FileAccess.open(_out.path_join(prefix + "results.txt"), FileAccess.WRITE)
	file.store_string("\n".join(_lines) + "\n")


func _tick(test: Node) -> void:
	test.call(&"tick")
	await test.get_tree().process_frame


# The bend at rest against a Sprite2D of the same pose and against the PNG itself (one texel per pixel), and against
# the Sprite2D at the test's on-screen scale. Target: identical, or within one level from filtering.
func _rest_check(test: Node) -> void:
	var bend: Bend = test.get(&"bend")
	var pose: Texture2D = bend.texture
	var fit: float = float(test.get(&"zoom")) * test.get(&"motion").r / bend.radius
	var shots: Array[SubViewport] = []
	for i: int in 4:
		shots.append(_still(test, i % 2 == 1, fit if i >= 2 else 0.0))
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var images: Array[Image] = []
	for view: SubViewport in shots:
		images.append(view.get_texture().get_image())
		view.queue_free()
	var plain: Image = _over(pose.get_image(), images[0].get_pixel(0, 0))
	for i: int in images.size():
		images[i].save_png(_out.path_join("rest_%s_%s.png" % [["sprite", "bend"][i % 2], "game" if i >= 2 else "1x"]))
	_note("rest, 1 texel per px: bend vs Sprite2D %s; bend vs the PNG itself %s" % [
		_diff_text(images[1], images[0]), _diff_text(images[1], plain)])
	_note("rest, game scale (%.3f): bend vs Sprite2D %s" % [fit, _diff_text(images[3], images[2])])


# fit 0 = one texel per pixel with the pivot at the pose's own spot; otherwise centred, fitted and turned upright.
func _still(test: Node, is_bend: bool, fit: float) -> SubViewport:
	var bend: Bend = test.get(&"bend")
	var size: Vector2i = test.get(&"panel") if fit > 0.0 else Vector2i(bend.texture.get_size())
	var view := SubViewport.new()
	view.size = size
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	test.add_child(view)
	var water := ColorRect.new()
	water.color = test.get(&"water")
	water.size = size
	view.add_child(water)
	var node: Node2D
	if is_bend:
		node = Bend.for_pose(TuningScript.load_all(), "puff", "small")
	else:
		var sprite := Sprite2D.new()
		sprite.texture = bend.texture
		sprite.centered = false
		sprite.offset = -bend.pivot
		node = sprite
	node.position = Vector2(size) * 0.5 if fit > 0.0 else bend.pivot
	node.scale = Vector2.ONE * (fit if fit > 0.0 else 1.0)
	node.rotation = -bend.heading if fit > 0.0 else 0.0
	view.add_child(node)
	return view


func _perf(test: Node, loop: int) -> void:
	var rids: Array[RID] = []
	for view: SubViewport in test.get(&"views"):
		rids.append(view.get_viewport_rid())
		RenderingServer.viewport_set_measure_render_time(rids[-1], true)
	var cost: Array[Array] = [[], []]
	var gpu: Array[Array] = [[], []]
	for _i: int in PERF_LOOPS * loop:
		await _tick(test)
		for side: int in 2:
			cost[side].append(test.get(&"cost_us")[side])
			gpu[side].append(RenderingServer.viewport_get_measured_render_time_gpu(rids[side]))
	for side: int in 2:
		_note("%s: update %s us, viewport GPU %s ms" % ["ab"[side], _stats(cost[side]), _stats(gpu[side])])
	var bend: Bend = test.get(&"bend")
	_note("bend mesh: %d triangles, one draw" % bend.triangles)


func _capture(test: Node, loop: int, prefix: String) -> void:
	var rig: PuffRig = test.get(&"rig")
	var swaps_before: int = rig.swaps
	var last: Array[Image] = [null, null]
	var steps: Array[Array] = [[], []]
	var first: Array[Image] = [null, null]
	var poses: PackedStringArray = []
	for n: int in loop + 1:
		await _tick(test)
		await RenderingServer.frame_post_draw
		var pair: Array[Image] = []
		for side: int in 2:
			var image: Image = (test.get(&"views")[side] as SubViewport).get_texture().get_image()
			image.convert(Image.FORMAT_RGB8)
			image.save_png(_out.path_join("%s%s_%02d.png" % [prefix, "ab"[side], n]))
			if last[side] != null:
				steps[side].append(_diff(image, last[side])[0])
			if first[side] == null:
				first[side] = image
			last[side] = image
			pair.append(image)
		_side_by_side(pair).save_png(_out.path_join("%sab_%02d.png" % [prefix, n]))
		if not poses.has(rig.pose):
			poses.append(rig.pose)
	var texture_changes: int = rig.swaps - swaps_before
	_note("%sa: %d pose swaps in the loop (poses %s); b: texture never changes" % [prefix, texture_changes,
		", ".join(poses)])
	for side: int in 2:
		var seam: float = steps[side][loop - 1]
		var body: Array = steps[side].slice(0, loop - 1)
		var drift: float = _diff(last[side], first[side])[0]
		_note("%s%s: frame step %s (mean |dRGB|); seam step %.2f = %.1fx the median; frame 60 vs 0 %.2f" % [
			prefix, "ab"[side], _stats(body), seam, seam / maxf(_median(body), 0.001), drift])


func _note(line: String) -> void:
	print(line)
	_lines.append(line)


# The pose's straight-alpha pixels over the water colour, as the viewport blends them.
static func _over(pose: Image, water: Color) -> Image:
	var out: Image = pose.duplicate()
	out.clear_mipmaps()
	out.convert(Image.FORMAT_RGBA8)
	for y: int in out.get_height():
		for x: int in out.get_width():
			var c: Color = out.get_pixel(x, y)
			out.set_pixel(x, y, Color(water.lerp(Color(c.r, c.g, c.b), c.a), 1.0))
	return out


# Mean and max |dRGB| in 0..255 levels, and how many pixels differ by more than one level.
static func _diff(a: Image, b: Image) -> Array:
	var x: PackedByteArray = _rgb(a)
	var y: PackedByteArray = _rgb(b)
	var total: int = 0
	var most: int = 0
	var over_one: int = 0
	for i: int in range(0, x.size(), 3):
		var d: int = maxi(maxi(absi(x[i] - y[i]), absi(x[i + 1] - y[i + 1])), absi(x[i + 2] - y[i + 2]))
		total += absi(x[i] - y[i]) + absi(x[i + 1] - y[i + 1]) + absi(x[i + 2] - y[i + 2])
		most = maxi(most, d)
		over_one += 1 if d > 1 else 0
	return [total / float(x.size()), most, over_one]


static func _diff_text(a: Image, b: Image) -> String:
	var d: Array = _diff(a, b)
	return "mean %.4f, max %d levels, %d px over 1 level" % d


static func _rgb(image: Image) -> PackedByteArray:
	var copy: Image = image.duplicate()
	copy.convert(Image.FORMAT_RGB8)
	return copy.get_data()


static func _side_by_side(pair: Array[Image]) -> Image:
	var size: Vector2i = pair[0].get_size()
	var out := Image.create_empty(size.x * 2 + 8, size.y, false, Image.FORMAT_RGB8)
	out.fill(Color(0.05, 0.05, 0.05))
	out.blit_rect(pair[0], Rect2i(Vector2i.ZERO, size), Vector2i.ZERO)
	out.blit_rect(pair[1], Rect2i(Vector2i.ZERO, size), Vector2i(size.x + 8, 0))
	return out


static func _median(values: Array) -> float:
	var sorted: Array = values.duplicate()
	sorted.sort()
	return float(sorted[floori(sorted.size() / 2.0)]) if not sorted.is_empty() else 0.0


static func _stats(values: Array) -> String:
	var sorted: Array = values.duplicate()
	sorted.sort()
	var p95: float = float(sorted[mini(sorted.size() - 1, int(sorted.size() * 0.95))])
	return "median %.3f, p95 %.3f, max %.3f" % [_median(values), p95, sorted[-1]]
