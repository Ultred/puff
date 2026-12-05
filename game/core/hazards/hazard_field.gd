class_name HazardField
extends RefCounted
## The hazards in a run: the generator adds them, the run steps them after Puff and drains what they did.

var hazards: Array[Hazard] = []
var seabed: Seabed
var width: float
var surface_y: float
var drop_behind_px: float
var max_threats: int

var _tuning: TuningData
var _seen: Dictionary[StringName, bool] = {}
var _events: Array[Dictionary] = []


func _init(tuning: TuningData) -> void:
	_tuning = tuning
	seabed = Seabed.new(tuning)
	width = tuning.num("field.width")
	surface_y = tuning.num("field.surface_y")
	drop_behind_px = tuning.num("field.drop_behind_px")
	max_threats = tuning.whole("generator.max_threats")
	# Watchers (the seabird) aren't placed: they live the whole run and pounce on what Puff does.
	var watcher_group: int = 0
	for id: StringName in HazardRegistry.watchers(tuning):
		watcher_group -= 1
		hazards.append(HazardRegistry.make(tuning, id, 0.0, watcher_group, {}, self, null))


func add(hazard: Hazard) -> void:
	hazards.append(hazard)


## One fixed step: every hazard moves and checks Puff; the ones that left are dropped.
func step(dt: float, puff: PuffModel) -> void:
	for hazard: Hazard in hazards:
		hazard.step(dt, puff, self)
	for i: int in range(hazards.size() - 1, -1, -1):
		if hazards[i].phase == Hazard.Phase.GONE:
			hazards.remove_at(i)


## Hands over what happened since the last call (Events.HAZARD_WARNED, STRUCK, HIT, BEATEN).
func drain_events() -> Array[Dictionary]:
	var out: Array[Dictionary] = _events.duplicate()
	_events.clear()
	return out


func emit(name: StringName, hazard: Hazard, data: Dictionary = {}) -> void:
	data[Hazard.KEY_HAZARD] = hazard.kind
	data[Hazard.KEY_LINK] = hazard.group
	Events.add(_events, name, data)


## True until a hazard of this kind has warned once this run, so its first warning is longer.
func is_new(kind: StringName) -> bool:
	return not _seen.has(kind)


func mark_seen(kind: StringName) -> void:
	_seen[kind] = true


func floor_at(world_x: float) -> float:
	return seabed.at(world_x)


## How many separate encounters (a pick's hazards count once) are warning or can hit right now.
func threats() -> int:
	return threat_groups().size()


## The encounters warning or able to hit right now, by group.
func threat_groups() -> Dictionary[int, bool]:
	var groups: Dictionary[int, bool] = {}
	for hazard: Hazard in hazards:
		if hazard.threatens():
			groups[hazard.group] = true
	return groups


## How far ahead of the screen's left edge the generator keeps the run placed: generator.ahead_s at Puff's speed,
## at least ahead_px, so a hazard exists in time to warn by time.
func planned_ahead(puff: PuffModel) -> float:
	return maxf(_tuning.num("generator.ahead_px"), puff.speed * _tuning.num("generator.ahead_s"))


## Encounters threatening now or due to start within `ahead_px` of Puff's travel; a watcher pounces only below the cap.
func has_room(puff: PuffModel, ahead_px: float, asking: Hazard) -> bool:
	var groups: Dictionary[int, bool] = {}
	var at: float = puff.distance + puff.puff_x
	for hazard: Hazard in hazards:
		if hazard == asking or not hazard.threat:
			continue
		var due: bool = hazard.phase == Hazard.Phase.WAIT and hazard.group > 0 \
			and hazard.x - at - hazard.lead_px(puff.speed) < ahead_px
		if hazard.threatens() or due:
			groups[hazard.group] = true
	return groups.size() < max_threats


## Hazards of a kind that are out (warning, chasing or leaving), not counting waiting ones or `other_than`.
func live(kind: StringName, other_than: Hazard = null) -> int:
	var count: int = 0
	for hazard: Hazard in hazards:
		if hazard.kind == kind and hazard != other_than \
				and hazard.phase != Hazard.Phase.WAIT and hazard.phase != Hazard.Phase.GONE:
			count += 1
	return count
