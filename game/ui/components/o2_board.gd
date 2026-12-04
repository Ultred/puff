class_name O2Board
extends HBoxContainer
## The O2 and Mega meters top-left: the kit's buoy, then the O2 bar (water revealed by amount) with the thin gold
## Mega bar tucked under it.

@export var scale_token: StringName = &"hud_scale"

var water := MeterBar.new()
var mega := MeterBar.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_theme_constant_override(&"separation", 0)
	var buoy: TextureRect = UiArt.icon(&"float", UiTokens.size(&"buoy"))
	buoy.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	add_child(buoy)
	var meters := VBoxContainer.new()
	meters.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meters.add_theme_constant_override(&"separation", int(-UiTokens.hud(&"mega_tuck")))
	add_child(meters)
	water.scale_token = scale_token
	meters.add_child(water)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var indent := Control.new()
	indent.custom_minimum_size.x = UiTokens.hud(&"mega_indent")
	line.add_child(indent)
	mega.piece = &"bar_gold"
	mega.scale_token = scale_token
	mega.empty_color = &"dark_wood"
	mega.key_water = false
	line.add_child(mega)
	meters.add_child(line)
