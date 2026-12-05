extends SceneTree
## Screenshots and frame times of the real run with the painted world: plays scenes/run/run.tscn on a scripted swim
## (W held in a set rhythm, restarting when Puff is caught), saves build/world/run_<s>s.png every shot_every_s, the
## first seabird warnings as run_seabird_<n>.png, and prints frame and render times (vsync off for the timing window).
## timeout 300 godot --path game --resolution 1280x720 --fixed-fps 60 -s res://tools/world_shots.gd [-- --name=calm]
## (--name replaces the "run" in the file names). During the first run it also saves <name>_stretch_NN.png each time
## the floor has moved one field width, so they join side by side into one long stretch of seabed.

const OUT := "../build/world"
const SHOTS_S := 40.0
const SHOT_EVERY_S := 5.0
const TIMING_FRAMES := 300
const SEABIRD_SHOTS := 2
const STRETCH_SHOTS := 8
## Seconds into a seabird's warning when its shot is taken (the shadow has grown in by then).
const SEABIRD_AT_S := 0.45
## Swim held for the first part of each beat (s), so Puff rises and sinks across the lane.
const BEATS: Array[Vector2] = [Vector2(1.3, 0.55), Vector2(0.9, 0.35), Vector2(1.6, 0.7), Vector2(1.1, 0.4)]

var _run: Node
var _held: bool = false
var _dir: String
var _birds: int = 0
var _bird_seen: Node
var _restarts: int = 0
var _name: String = "run"


func _initialize() -> void:
	_dir = ProjectSettings.globalize_path("res://").path_join(OUT).simplify_path()
	DirAccess.make_dir_recursive_absolute(_dir)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--name="):
			_name = arg.trim_prefix("--name=")


func _process(_delta: float) -> bool:
	if _run == null:
		_run = ShotUtil.start_run(root)
		_play()
	return false


func _play() -> void:
	var t: float = 0.0
	var next_shot: float = SHOT_EVERY_S
	var field_w: float = root.get_node("Tuning").get(&"data").call(&"num", "field.width")
	var next_stretch: float = 0.0
	var stretches: int = 0
	while t < SHOTS_S:
		await process_frame
		t += 1.0 / 60.0
		_swim(t)
		if _restart_if_over():
			stretches = STRETCH_SHOTS
		var travelled: float = float(_run.call(&"world").get(&"model").get(&"distance"))
		if stretches < STRETCH_SHOTS and travelled >= next_stretch:
			next_stretch = travelled + field_w
			await _save("%s_stretch_%02d" % [_name, stretches])
			stretches += 1
		if t >= next_shot:
			next_shot += SHOT_EVERY_S
			await _save("%s_%02ds" % [_name, int(t)])
		if _birds < SEABIRD_SHOTS and _seabird_warning():
			_birds += 1
			await _save("%s_seabird_%d" % [_name, _birds])
	await _time()
	_press(false)
	print("saved shots to %s (restarts %d)" % [_dir, _restarts])
	quit(0)


func _swim(t: float) -> void:
	var cycle: float = 0.0
	for b: Vector2 in BEATS:
		cycle += b.x
	var at: float = fmod(t, cycle)
	for b: Vector2 in BEATS:
		if at < b.x:
			_press(at < b.y)
			return
		at -= b.x


func _press(down: bool) -> void:
	if down == _held:
		return
	_held = down
	var key := InputEventKey.new()
	key.keycode = KEY_W
	key.physical_keycode = KEY_W
	key.pressed = down
	Input.parse_input_event(key)


func _restart_if_over() -> bool:
	var state: Object = _run.call(&"world")
	if state != null and state.call(&"is_over"):
		_restarts += 1
		_run.call(&"_start")
		return true
	return false


func _seabird_warning() -> bool:
	for view: Node in _run.get_node("Hazards").get_children():
		if view == _bird_seen or view.get(&"item").get(&"kind") != &"seabird" or not view.call(&"warning"):
			continue
		if view.get(&"phase_t") >= SEABIRD_AT_S:
			_bird_seen = view
			return true
	return false


func _save(file: String) -> void:
	await ShotUtil.shot(root, OUT + "/", file)


func _time() -> void:
	var rid: RID = root.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var cpu: float = 0.0
	var gpu: float = 0.0
	var started: int = Time.get_ticks_usec()
	for i: int in TIMING_FRAMES:
		_swim(float(i) / 60.0)
		_restart_if_over()
		await process_frame
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
	var mean: float = float(Time.get_ticks_usec() - started) / float(TIMING_FRAMES) / 1000.0
	var line: String = "run, vsync off, %d frames, window %s: frame %.3f ms, render cpu %.3f ms, gpu %.3f ms" % [
		TIMING_FRAMES, str(DisplayServer.window_get_size()), mean, cpu / TIMING_FRAMES, gpu / TIMING_FRAMES]
	print(line)
	var f := FileAccess.open(_dir.path_join("frame_times.txt"), FileAccess.WRITE)
	f.store_line(line)
