class_name O2Board
extends HBoxContainer
## The O2 and Mega meters top-left: the blue bubbles icon, then the kit's long O2 bar (water revealed by amount) as
## tall as a HUD board, with the star and the thin gold Mega bar tucked under it (hud.mega_span of the water's length).
## During the low-O2 alarm the bubbles cross-fade to the red ones and shiver while the water pulses red; O2Life
## (hits, gulps, bubbles, the full Mega pop) does the rest.

var water := MeterBar.new()
var mega := MeterBar.new()
var life := O2Life.new()
var _low_icon: TextureRect
var _icon_list: Array[TextureRect] = []
var _fade: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	add_theme_constant_override(&"separation", int(UiTokens.size(&"gap_tight")))
	var board_h: float = UiTokens.hud(&"board_h")
	var icon_side: float = UiTokens.hud(&"o2_icon")
	var icons := Control.new()
	icons.custom_minimum_size = Vector2(icon_side, board_h)
	icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icons.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	for piece: StringName in [&"icon_o2", &"icon_o2_low"]:
		var icon: TextureRect = UiArt.icon(piece, icon_side)
		icon.size = Vector2(icon_side, icon_side)
		icon.position.y = (board_h - icon_side) * 0.5
		icons.add_child(icon)
		_low_icon = icon
		_icon_list.append(icon)
	_low_icon.modulate.a = 0.0
	add_child(icons)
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
	var star: TextureRect = UiArt.icon(&"icon_star", UiTokens.hud(&"mega_icon"))
	star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var indent := Control.new()
	indent.custom_minimum_size.x = maxf(span.x - star.custom_minimum_size.x, 0.0)
	line.add_child(indent)
	line.add_child(star)
	mega.piece = &"bar_gold"
	mega.divisor = float(UiArt.entry(&"bar_gold")["size"][0]) / ((span.y - span.x) * UiTokens.hud(&"mega_span"))
	mega.empty_color = &"dark_wood"
	mega.key_water = false
	line.add_child(mega)
	meters.add_child(line)
	add_child(life)
	life.setup(self, water, mega, _icon_list)


## The low-O2 alarm: the water pulses red, the bubbles cross-fade to the red ones and shiver.
func set_alarm(on: bool) -> void:
	water.set_alarm(on)
	life.set_low(on)
	if _fade != null and _fade.is_valid():
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_low_icon, ^"modulate:a", 1.0 if on else 0.0, UiTokens.motion(&"icon_fade_s"))
