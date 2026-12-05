extends "res://platform/audio/audio.gd"
## PC, tests and the sim: no speaker, it only remembers each cue so tests can check them.

var cues: Array[StringName] = []


func cue(id: StringName, _strength: float = 1.0) -> void:
	cues.append(id)
