class_name AudioService
extends RefCounted
## The audio service: named sound cues (data/cues.json "sound"). Game code calls Services.audio.cue(id); it stays silent
## until the sound for an id is rendered into assets/audio/ and a real service plays it.


func cue(_id: StringName, _strength: float = 1.0) -> void:
	pass
