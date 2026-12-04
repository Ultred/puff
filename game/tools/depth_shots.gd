extends RefCounted
## Screenshots and frame times for tools/depth_test.tscn: steps the scripted run to script.shots_at_s, then saves
## build/depth/all_on.png, all_off.png, only_<effect>.png (that effect alone on) and occluder_over_puff.png, and
## times frames all on and all off with vsync off (build/depth/frame_times.txt).

const OUT := "../build/depth"
const MAX_WAIT_S := 40
## An occluder this see-through is mid-fade over Puff.
const FADED := 0.6


func run(test: Node2D) -> void:
	var dir: String = ProjectSettings.globalize_path("res://").path_join(OUT).simplify_path()
	DirAccess.make_dir_recursive_absolute(dir)
	var depth: Dictionary = test.get(&"depth")
	var frames: int = int(float(depth["script"]["shots_at_s"]) * 60.0)
	for i: int in frames:
		test.call(&"tick", true)
		if i % 30 == 0:
			await test.get_tree().process_frame
	await _shot(test, dir, "all_on", true, "")
	await _shot(test, dir, "all_off", false, "")
	for effect: Dictionary in depth["effects"]:
		await _shot(test, dir, "only_" + String(effect["id"]), false, String(effect["id"]))
	await _occluder_shot(test, dir)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var report: PackedStringArray = ["frame times over %d frames, vsync off, window %s" % [
		int(depth["readout"]["timing_frames"]), str(DisplayServer.window_get_size())]]
	report.append(await _time(test, true, int(depth["readout"]["timing_frames"])))
	report.append(await _time(test, false, int(depth["readout"]["timing_frames"])))
	var f := FileAccess.open(dir.path_join("frame_times.txt"), FileAccess.WRITE)
	f.store_string("\n".join(report) + "\n")
	print("\n".join(report))
	print("saved shots to %s" % dir)


func _shot(test: Node2D, dir: String, file: String, all: bool, only: String) -> void:
	test.call(&"set_all", all)
	if only != "":
		var on: Dictionary = test.get(&"on")
		on[only] = true
	for i: int in 3:
		test.call(&"tick", false)
		await test.get_tree().process_frame
	await RenderingServer.frame_post_draw
	test.get_viewport().get_texture().get_image().save_png(dir.path_join(file + ".png"))


# Runs on (all effects shown) until a foreground occluder has faded over Puff, then saves occluder_over_puff.png.
func _occluder_shot(test: Node2D, dir: String) -> void:
	test.call(&"set_all", true)
	var front: DepthStack = test.get(&"front")
	for i: int in 60 * MAX_WAIT_S:
		test.call(&"tick", true)
		if i % 30 == 0:
			await test.get_tree().process_frame
		for layer: DepthLayer in front.layers:
			for child: Node in layer.get_children():
				if child is Sprite2D and (child as Sprite2D).modulate.a < FADED:
					await _shot(test, dir, "occluder_over_puff", true, "")
					return
	print("no occluder crossed Puff within %d s" % MAX_WAIT_S)


func _time(test: Node2D, all: bool, frames: int) -> String:
	test.call(&"set_all", all)
	var cpu: float = 0.0
	var gpu: float = 0.0
	var started: int = Time.get_ticks_usec()
	for i: int in frames:
		test.call(&"tick", true)
		await test.get_tree().process_frame
		var ms: Vector3 = test.call(&"frame_times")
		cpu += ms.y
		gpu += ms.z
	var mean: float = float(Time.get_ticks_usec() - started) / float(frames) / 1000.0
	return "all %s: frame %.3f ms, render cpu %.3f ms, gpu %.3f ms" % [
		"on " if all else "off", mean, cpu / frames, gpu / frames]
