extends SceneTree
## Films the pop test's scripted run (tools/pop_probe.gd) and saves a strip of frames around every pose swap to
## build/rig/swap_NN_<from>_<to>.png (2 frames before the cut, then every 2nd frame for 200 ms), plus
## swap_swim.png (the swim look, which must never swap). Each strip is cropped to Puff's size at its start.
## Needs a window:
## godot --path game -s res://tools/swap_shots.gd

const OUT := "../build/rig"
const VIEW := Vector2i(400, 400)
const CELL := 200
const ZOOM := 1.5
const WATER := Color(0.1, 0.38, 0.5)
const BEFORE := 2
const AFTER := 12
const EVERY := 2
const SWIM_FRAMES: Array[int] = [55, 62, 70, 80, 95, 120, 150, 155, 162, 170]

var _out: String = ProjectSettings.globalize_path("res://").path_join(OUT).simplify_path()


func _initialize() -> void:
	process_frame.connect(_run, CONNECT_ONE_SHOT)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	for old: String in DirAccess.get_files_at(_out):
		if old.begins_with("swap_"):
			DirAccess.remove_absolute(_out.path_join(old))
	var view := SubViewport.new()
	view.size = VIEW
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var water := ColorRect.new()
	water.color = WATER
	water.size = VIEW
	view.add_child(water)
	var holder := Node2D.new()
	holder.position = Vector2(VIEW) * 0.5
	holder.scale = Vector2.ONE * ZOOM
	view.add_child(holder)
	var probe: Object = load("res://tools/pop_probe.gd").new()
	probe.call("begin", holder)
	var rig: PuffRig = probe.get("rig")
	var recent: Array[Image] = []
	var strip: Array[Image] = []
	var left: int = -1
	var name: String = ""
	var r: float = 0.0
	var count: int = 0
	var from: String = rig.pose
	var swim: Array[Image] = []
	for i: int in probe.call("scripted_frames"):
		probe.call("step", i)
		await RenderingServer.frame_post_draw
		var shot: Image = view.get_texture().get_image()
		recent.append(shot)
		if recent.size() > BEFORE + 1:
			recent.pop_front()
		if SWIM_FRAMES.has(i):
			swim.append(shot)
		if rig.swapped() and left < 0:
			name = "swap_%02d_%s_%s" % [count, from, rig.pose]
			count += 1
			strip = [recent[0], shot]
			r = rig.motion.r
			left = AFTER
		elif left >= 0:
			left -= 1
			if (AFTER - left) % EVERY == 0:
				strip.append(shot)
			if left == 0:
				_save_strip(strip, name, r)
				left = -1
		if rig.swapped():
			from = rig.pose
	if left >= 0:
		_save_strip(strip, name, r)
	_save_strip(swim, "swap_swim", 20.0)
	print("%d swaps filmed to %s" % [count, _out])
	quit(0)


func _save_strip(frames: Array[Image], name: String, r: float) -> void:
	var side: int = clampi(roundi(r * ZOOM * 4.4), 64, VIEW.x)
	var crop := Rect2i((VIEW - Vector2i.ONE * side) / 2, Vector2i.ONE * side)
	var row := Image.create_empty(CELL * frames.size(), CELL, false, Image.FORMAT_RGBA8)
	for i: int in frames.size():
		var image: Image = frames[i].get_region(crop)
		image.convert(Image.FORMAT_RGBA8)
		image.resize(CELL, CELL, Image.INTERPOLATE_LANCZOS)
		row.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i(CELL * i, 0))
	row.save_png(_out.path_join(name + ".png"))
