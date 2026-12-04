class_name O2Board
extends HBoxContainer
## The O2 and Mega meters top-left: an "O2" label, then the kit's long O2 bar (water revealed by amount) as tall as a
## HUD board, with the thin gold Mega bar tucked under it from where the water starts (hud.mega_span of its length).

var water := MeterBar.new()
var mega := MeterBar.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	add_theme_constant_override(&"separation", int(UiTokens.hud(&"gap") * 0.5))
	var board_h: float = UiTokens.hud(&"board_h")
	var label := Label.new()
	label.theme_type_variation = &"HudLabel"
	label.text = Tuning.data.text("strings.hud.o2_label")
	label.custom_minimum_size.y = board_h
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	add_child(label)
	var meters := VBoxContainer.new()
	meters.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meters.add_theme_constant_override(&"separation", int(-UiTokens.hud(&"mega_tuck")))
	add_child(meters)
	var o2_size: Array = UiArt.entry(&"bar_o2")["size"]
	water.divisor = float(o2_size[1]) / board_h
	meters.add_child(water)
	var span: Vector2 = UiArt.fill_span(&"bar_o2") * float(o2_size[0]) / water.divisor
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override(&"separation", 0)
	var indent := Control.new()
	indent.custom_minimum_size.x = span.x
	line.add_child(indent)
	mega.piece = &"bar_gold"
	mega.divisor = float(UiArt.entry(&"bar_gold")["size"][0]) / ((span.y - span.x) * UiTokens.hud(&"mega_span"))
	mega.empty_color = &"dark_wood"
	mega.key_water = false
	line.add_child(mega)
	meters.add_child(line)
