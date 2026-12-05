class_name Events
extends RefCounted
## Event names core appends to an events list; the run scene drains the list each frame and hands each to its handler.

const GULP := &"gulp"
const BOOST := &"boost"
const CHAIN := &"chain"
const FLOW_UP := &"flow_up"
const FLOW_DOWN := &"flow_down"
const FLOW_LOST := &"flow_lost"
const FEVER_START := &"fever_start"
const FEVER_END := &"fever_end"
const MEGA_START := &"mega_start"
const MEGA_BOOST := &"mega_boost"
const MEGA_END := &"mega_end"
const THUD := &"thud"
const HURT := &"hurt"
## A Bubble Shield was taken; one while a shield is already on doesn't stack (the bubble only refreshes).
const SHIELD_UP := &"shield_up"
const SHIELD_SAVED := &"shield_saved"
## A Bubble Shield taken while one is on: it refreshes and pays a small bonus.
const SHIELD_BONUS := &"shield_bonus"
const CAUGHT := &"caught"
const FAINT := &"faint"
## A hazard's warning started (marker, shadow, reach zone, creak); `first`: its kind's first warning this run.
const HAZARD_WARNED := &"hazard_warned"
## A hazard struck (lunge, dive, snap shut, growl): sound and shake only.
const HAZARD_STRUCK := &"hazard_struck"
## A hazard reached Puff: the run calls PuffModel.hit(), and if `lose_linked`, loses the pickups placed with it.
const HAZARD_HIT := &"hazard_hit"
## Puff beat a hazard: `points` (Score.add), `award` (Score.award), `stats`, kind extras (`push_vy`, `lose_linked`).
const HAZARD_BEATEN := &"hazard_beaten"
## Puff knocked a hazard away (a hazard_beaten outcome turned into its own event by data/cues.json "outcomes").
const BONK := &"bonk"

const KEY_NAME := &"name"


static func add(list: Array[Dictionary], name: StringName, data: Dictionary = {}) -> void:
	var event: Dictionary = data.duplicate()
	event[KEY_NAME] = name
	list.append(event)


static func count(list: Array[Dictionary], name: StringName) -> int:
	var found: int = 0
	for event: Dictionary in list:
		if event[KEY_NAME] == name:
			found += 1
	return found
