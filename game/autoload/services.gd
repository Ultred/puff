extends Node
## Creates the platform services once; game code calls Services.<name> and never builds one itself.

const FrameLog := preload("res://platform/perf/frame_log.gd")
const HapticsService := preload("res://platform/haptics/haptics.gd")
const HandheldHaptics := preload("res://platform/haptics/android/handheld_haptics.gd")
const FakeHaptics := preload("res://platform/haptics/fake/fake_haptics.gd")

var perf: Node
var haptics: HapticsService = HandheldHaptics.new() if OS.has_feature("mobile") else FakeHaptics.new()


func _ready() -> void:
	perf = FrameLog.new()
	add_child(perf)
