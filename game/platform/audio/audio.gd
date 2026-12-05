class_name AudioService
extends RefCounted
## The audio service: named sound cues (data/cues.json "sound"). Game code calls Services.audio.cue(id); it stays silent
## until the sound for an id is rendered into assets/audio/ and a real service plays it.


## `strength` is the volume, `pitch` the playback speed (1 = as rendered; a pickup chime climbs it).
func cue(_id: StringName, _strength: float = 1.0, _pitch: float = 1.0) -> void:
	pass
