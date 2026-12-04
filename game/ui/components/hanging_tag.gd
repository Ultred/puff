class_name HangingTag
extends PressableButton
## A wooden tag hanging from its rope knot (menu buttons on Home, tabs in the Crab Shack), cut from the kit's tag
## string: it swings in from the knot and settles, presses like any wooden button, and the caption sits on the tag.

@export var piece: StringName = &"tag_light"
@export var swing_on_ready: bool = true


func _ready() -> void:
	var art: Texture2D = UiArt.texture(piece)
	var k: float = UiTokens.size(&"tag_w") / art.get_width()
	custom_minimum_size = art.get_size() * k
	if caption_style == &"":
		caption_style = &"InkLabel"
	super()
	var knot: float = UiArt.pivot(piece).y * k + custom_minimum_size.x * 0.4
	caption.offset_top = knot
	pivot_offset = UiArt.pivot(piece) * k
	if swing_on_ready:
		swing_in()


func swing_in() -> void:
	UiMotion.swing_in(self)


func _make_art() -> Control:
	var rect: TextureRect = UiArt.icon(piece, 0.0)
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	return rect
