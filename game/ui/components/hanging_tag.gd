class_name HangingTag
extends Control
## A wooden tag on a rope (menu buttons on Home, tabs in the Crab Shack): it swings in from its pivot at the top of
## the rope and settles, and the tag itself is a plank button.

signal pressed

@export var caption_key: String = ""
@export var piece: StringName = &"plank_light"
@export var swing_on_ready: bool = true

var button := PlankButton.new()


func _ready() -> void:
	var rope_h: float = UiTokens.size(&"tag_rope")
	var tag := Vector2(UiTokens.size(&"tag_w"), UiTokens.size(&"tag_h"))
	custom_minimum_size = Vector2(tag.x, rope_h + tag.y)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rope: TextureRect = UiArt.icon(&"rope_v", 0.0)
	rope.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	rope.stretch_mode = TextureRect.STRETCH_TILE
	rope.size = Vector2(rope.texture.get_width(), rope_h)
	rope.position = Vector2((tag.x - rope.size.x) * 0.5, 0.0)
	add_child(rope)
	button.piece = piece
	button.caption_key = caption_key
	button.caption_style = &"InkLabel"
	button.position = Vector2(0.0, rope_h)
	button.size = tag
	button.pressed.connect(pressed.emit)
	add_child(button)
	var nail: TextureRect = UiArt.icon(&"nail", UiTokens.size(&"nail"))
	nail.position = Vector2((tag.x - nail.custom_minimum_size.x) * 0.5, UiTokens.size(&"pad") * 0.5)
	button.face.add_child(nail)
	pivot_offset = Vector2(tag.x * 0.5, 0.0)
	if swing_on_ready:
		swing_in()


func swing_in() -> void:
	UiMotion.swing_in(self)
