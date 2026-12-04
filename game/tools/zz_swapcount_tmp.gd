extends SceneTree

func _initialize() -> void:
	process_frame.connect(_run, CONNECT_ONE_SHOT)

func _run() -> void:
	var probe: Object = load("res://tools/pop_probe.gd").new()
	probe.call("run", root)
	var sw: Array = probe.get("swaps")
	var a := sw.filter(func(t: float) -> bool: return t < 100.0)
	var b := sw.filter(func(t: float) -> bool: return t >= 100.0)
	var gap := INF
	for i in range(1, sw.size()):
		gap = minf(gap, sw[i] - sw[i - 1])
	print("swaps scripted %d / 22.5 s, chaos %d / 12 s, min gap %.3f" % [a.size(), b.size(), gap])
	print(a)
	quit(0)
