class_name PearlCounter
extends HBoxContainer
## The pearl count as text: the kit's sticker pearl and the number, no board (a menu can put it on a plank).

var _count := Label.new()


func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", int(UiTokens.size(&"gap_tight")))
	add_child(UiArt.icon(&"pearl", UiTokens.size(&"pearl_icon")))
	_count.theme_type_variation = &"HudNumber"
	add_child(_count)
	set_count(0)


func set_count(value: int) -> void:
	_count.text = UiFormat.whole(value)


func count_text() -> String:
	return _count.text


func set_number_size(font_size: int) -> void:
	_count.add_theme_font_size_override(&"font_size", font_size)
