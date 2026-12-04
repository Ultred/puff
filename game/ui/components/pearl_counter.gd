class_name PearlCounter
extends PlankPanel
## The pearl count on a plank: the sticker pearl and the number.

var _count := Label.new()


func _ready() -> void:
	super()
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", int(UiTokens.size(&"gap")))
	row.add_child(UiArt.icon(&"pearl", UiTokens.size(&"pearl_icon")))
	_count.theme_type_variation = &"HudNumber"
	row.add_child(_count)
	add_child(row)
	set_count(0)


func set_count(value: int) -> void:
	_count.text = UiFormat.whole(value)
