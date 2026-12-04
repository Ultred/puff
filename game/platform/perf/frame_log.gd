extends Node
## Prints frame-time percentiles to the log (logcat on Android) every few seconds.

const WINDOW_SECONDS := 5.0

var _times: PackedFloat32Array = PackedFloat32Array()
var _elapsed: float = 0.0


func _process(delta: float) -> void:
	_times.append(delta * 1000.0)
	_elapsed += delta
	if _elapsed < WINDOW_SECONDS:
		return
	var sorted: PackedFloat32Array = _times.duplicate()
	sorted.sort()
	var n: int = sorted.size()
	var p50: float = sorted[int(n * 0.5)]
	var p95: float = sorted[mini(n - 1, int(n * 0.95))]
	var worst: float = sorted[n - 1]
	print("[frame] n=%d p50=%.1fms p95=%.1fms max=%.1fms fps=%d" % [n, p50, p95, worst, Engine.get_frames_per_second()])
	_times.clear()
	_elapsed = 0.0
