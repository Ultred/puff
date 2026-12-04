class_name RoundButton
extends PressableButton
## A round wooden icon button from the kit (btn_pause, btn_play, btn_settings, ...), a full thumb-size target.

@export var piece: StringName = &"btn_pause"
@export var size_token: StringName = &"round_button"


func _ready() -> void:
	var side: float = UiTokens.size(size_token)
	custom_minimum_size = Vector2(side, side)
	super()


func _make_art() -> Control:
	return UiArt.icon(piece, UiTokens.size(size_token))
