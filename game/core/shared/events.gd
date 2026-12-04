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
const SHIELD_SAVED := &"shield_saved"
const CAUGHT := &"caught"
const FAINT := &"faint"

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
