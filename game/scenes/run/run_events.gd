class_name RunEvents
extends Node
## Drains the run's events each frame: Puff's rig reacts to each, then its handler runs (buzzes and status words
## from data/cues.json), and every event, a named outcome too, goes out for the effects.

## The run ended; `cause` is the event that ended it (faint or caught).
signal ended(cause: StringName)
## A status word to pop over Puff (a strings.status key).
signal status_popped(key: String)
## A shake pulse is called for (a cue with "shake": FEVER or Mega start, a Mega smash).
signal shaken
## Any event, after the rig and its cue have had it (FxSpawner.on_event).
signal happened(event: Dictionary)

var _puff: PuffRig
var _handlers: Dictionary = {}
var _outcomes: Dictionary = {}
var _beaten_fast: Dictionary = {}


func setup(puff: PuffRig) -> void:
	_puff = puff
	var cues: Dictionary = Tuning.data.table("cues.events")
	for name: String in cues:
		_handlers[StringName(name)] = _cue.bind(cues[name])
	_outcomes = Tuning.data.table("cues.outcomes")
	_beaten_fast = Tuning.data.table("cues.beaten_fast")
	_handlers[Events.HAZARD_BEATEN] = _beaten
	_handlers[Events.FAINT] = _end
	_handlers[Events.CAUGHT] = _end


func drain(events: Array[Dictionary]) -> void:
	for event: Dictionary in events:
		_puff.react(event)
		var handler: Callable = _handlers.get(event[Events.KEY_NAME], Callable())
		if handler.is_valid():
			handler.call(event)
		happened.emit(event)


func _cue(_event: Dictionary, cue: Dictionary) -> void:
	if cue.has("haptic_ms"):
		Services.haptics.pulse(int(cue["haptic_ms"]))
	if cue.has("sound"):
		Services.audio.cue(StringName(cue["sound"]))
	if cue.get("shake", false):
		shaken.emit()
	if cue.has("status"):
		status_popped.emit(String(cue["status"]))


# An outcome named in cues.json (a bonk) becomes its own event for the rig and its cue; any other pops FAST! when fast.
func _beaten(event: Dictionary) -> void:
	var outcome: Dictionary = _outcomes.get(String(event.get(Hazard.KEY_OUTCOME, &"")), {})
	if outcome.has("cue"):
		_cue(event, outcome["cue"])
	if outcome.has("event"):
		var named: Dictionary = event.duplicate()
		named[Events.KEY_NAME] = StringName(outcome["event"])
		drain([named])
	elif event.get(RunState.KEY_FAST, false):
		_cue(event, _beaten_fast)


func _end(event: Dictionary) -> void:
	ended.emit(event[Events.KEY_NAME])
