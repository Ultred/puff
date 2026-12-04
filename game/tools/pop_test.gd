extends SceneTree
## Runs the pop test (tools/pop_probe.gd) headless and prints every flagged frame; exits 1 if any part popped.
## Run: godot --headless --path game -s res://tools/pop_test.gd  (add -- --all to print every flag)

const SHOWN := 40


# The root is not in the tree until the first frame, and the rig needs its _ready.
func _initialize() -> void:
	process_frame.connect(_run, CONNECT_ONE_SHOT)


# The probe is loaded here, not named: a -s script compiles before the autoloads exist.
func _run() -> void:
	var probe: Object = load("res://tools/pop_probe.gd").new()
	if probe == null:
		quit(2)
		return
	var flags: Array[String] = probe.call("run", root)
	var shown: int = flags.size() if OS.get_cmdline_user_args().has("--all") else SHOWN
	for line: String in flags.slice(0, shown):
		print(line)
	if flags.size() > shown:
		print("... and %d more" % (flags.size() - shown))
	print("pop test: %d frames, %d flags; worst move %.2f px, alpha %.3f, scale %.3f" % [
		probe.get("frames"), flags.size(), probe.get("worst")["move_px"], probe.get("worst")["alpha"],
		probe.get("worst")["scale"],
	])
	var swaps: Array = probe.get("swaps")
	print("swaps: %d scripted, %d chaos; %.2f a second; worst turn %.1f deg" % [
		swaps.filter(func(t: float) -> bool: return t < 100.0).size(),
		swaps.filter(func(t: float) -> bool: return t >= 100.0).size(),
		probe.call("swap_rate"), probe.get("worst")["turn_deg"],
	])
	print("went through: %s" % ", ".join(PackedStringArray((probe.get("seen") as Dictionary).keys())))
	quit(1 if flags.size() > 0 else 0)
