class_name PearlCounter
extends HBoxContainer
## The pearl count as text: the kit's sticker pearl and the number, no board (a menu can put it on a plank).

var _count := Label.new()
var _icon: TextureRect
var _punch: Tween


func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", int(UiTokens.size(&"gap_tight")))
	_icon = UiArt.icon(&"pearl", UiTokens.size(&"pearl_icon"))
	add_child(_icon)
	_count.theme_type_variation = &"HudNumber"
	add_child(_count)
	set_count(0)


func set_count(value: int) -> void:
	_count.text = UiFormat.whole(value)


## Where a pearl flying in lands: the middle of the icon, in canvas px.
func icon_centre() -> Vector2:
	return _icon.get_global_rect().get_center()


## A little pop of the icon and the number (a pearl landed), data theme.json "pearl_flight".
func punch() -> void:
	if _punch != null and _punch.is_valid():
		_punch.kill()
	var big := Vector2.ONE * UiTokens.num("pearl_flight.punch_scale")
	var up: float = UiTokens.num("pearl_flight.up_s")
	_punch = create_tween().set_parallel(true)
	for part: Control in [_icon, _count]:
		part.pivot_offset = part.size * 0.5
		_punch.tween_property(part, ^"scale", big, up).set_ease(Tween.EASE_OUT)
		var settle: PropertyTweener = _punch.tween_property(part, ^"scale", Vector2.ONE, UiTokens.num("pearl_flight.down_s"))
		settle.set_delay(up).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func count_text() -> String:
	return _count.text


func set_number_size(font_size: int) -> void:
	_count.add_theme_font_size_override(&"font_size", font_size)
