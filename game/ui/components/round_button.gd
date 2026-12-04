class_name FloatButton
extends PressableButton
## A round wooden float with an icon on it (pause, settings), a full thumb-size target.

@export var icon_piece: StringName = &"icon_pause"


func _ready() -> void:
	var side: float = UiTokens.size(&"float")
	custom_minimum_size = Vector2(side, side)
	super()
	var mark: TextureRect = UiArt.icon(icon_piece, UiTokens.size(&"float_icon"))
	mark.size = mark.custom_minimum_size
	mark.position = (Vector2(side, side) - mark.size) * 0.5
	face.add_child(mark)


func _make_art() -> Control:
	return UiArt.icon(&"float", UiTokens.size(&"float"))
