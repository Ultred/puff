class_name ThumbInput
extends Node
## Turns touches (every finger by index) and the keyboard into the two held flags swim and puff.

# Keyboard for testing on the PC: one mouse is one finger, so a key holds the other thumb.
const SWIM_KEYS: Array[Key] = [KEY_UP, KEY_W]
const PUFF_KEYS: Array[Key] = [KEY_SPACE]

var swim: bool = false
var puff: bool = false
var swap_sides: bool = false:
	set(value):
		swap_sides = value
		_release_all()

# A finger keeps the side it landed on, so a thumb drifting past the middle never flips the action.
var _fingers: Dictionary = {}


func _input(event: InputEvent) -> void:
	if not event is InputEventScreenTouch:
		return
	var touch := event as InputEventScreenTouch
	if touch.pressed:
		_fingers[touch.index] = ThumbZones.side_at(touch.position.x, _width(), swap_sides)
	else:
		_fingers.erase(touch.index)
	_refresh()


func _notification(what: int) -> void:
	# A backgrounded app or a system gesture never sends the release, so a thumb would stay held.
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_release_all()


func _process(_delta: float) -> void:
	_refresh()


func _release_all() -> void:
	_fingers.clear()
	_refresh()


func _refresh() -> void:
	var sides: Array = _fingers.values()
	swim = sides.has(ThumbZones.Side.SWIM) or _any_pressed(SWIM_KEYS)
	puff = sides.has(ThumbZones.Side.PUFF) or _any_pressed(PUFF_KEYS)


func _width() -> float:
	return get_viewport().get_visible_rect().size.x


func _any_pressed(keys: Array[Key]) -> bool:
	for key: Key in keys:
		if Input.is_physical_key_pressed(key):
			return true
	return false
