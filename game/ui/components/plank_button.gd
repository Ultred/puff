class_name PlankButton
extends PressableButton
## A painted plank button (any plank piece), at least the token button height.

@export var piece: StringName = &"plank_wood"


func _ready() -> void:
	custom_minimum_size.y = UiTokens.size(&"button_h")
	super()


func _make_art() -> Control:
	return UiArt.patch(piece)
