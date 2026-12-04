class_name RunEvents
extends Node
## Drains the model's events each frame and hands each to its handler; cues (pop, flash, buzz) come from data/cues.json.

## The run ended; `cause` is the event that ended it (faint or caught).
signal ended(cause: StringName)

var _puff: PuffPlaceholder
var _handlers: Dictionary = {}


func setup(puff: PuffPlaceholder) -> void:
	_puff = puff
	var cues: Dictionary = Tuning.data.table("cues.events")
	for name: String in cues:
		_handlers[StringName(name)] = _cue.bind(cues[name])
	_handlers[Events.FAINT] = _end
	_handlers[Events.CAUGHT] = _end


func drain(events: Array[Dictionary]) -> void:
	for event: Dictionary in events:
		var handler: Callable = _handlers.get(event[Events.KEY_NAME], Callable())
		if handler.is_valid():
			handler.call(event)


func _cue(_event: Dictionary, cue: Dictionary) -> void:
	_puff.cue(cue.get("pop", 0.0), cue.get("flash_s", 0.0))
	if cue.has("haptic_ms"):
		Services.haptics.pulse(int(cue["haptic_ms"]))


func _end(event: Dictionary) -> void:
	ended.emit(event[Events.KEY_NAME])
