class_name O2Board
extends Control
## The air gauge top-left, one painted piece (the plank, its porthole, the O2 tube and the Mega groove with the star):
## the blue bubble icon sits in the porthole behind the frame, the water strip fills the tube and the gold strip the
## groove, each revealed by amount (MeterBar). During the low-O2 alarm the bubbles turn pale and shrink a little, as
## if deflating, and shiver while the water brightens and dims; nothing turns red. O2Life (hits, gulps, bubbles, the
## full Mega pop) does the rest.

var water := MeterBar.new()
var mega := MeterBar.new()
var life := O2Life.new()
var _icon: TextureRect
var _icon_list: Array[TextureRect] = []
var _fade: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var entry: Dictionary = UiArt.entry(&"gauge")
	var source := Vector2(float(entry["size"][0]), float(entry["size"][1]))
	var k: float = UiTokens.hud(&"gauge_w") / source.x
	custom_minimum_size = source * k
	size = source * k
	var porthole: Array = entry["porthole"]
	var side: float = float(porthole[2]) * 2.0 * k * UiTokens.hud(&"gauge_icon")
	_icon = UiArt.icon(&"gauge_icon", side)
	_icon.size = Vector2(side, side)
	_icon.position = Vector2(float(porthole[0]), float(porthole[1])) * k - _icon.size * 0.5
	_icon.pivot_offset = _icon.size * 0.5
	add_child(_icon)
	_icon_list.append(_icon)
	var frame: TextureRect = UiArt.icon(&"gauge", 0.0)
	frame.texture = UiArt.texture(&"gauge", 1.0 / k)
	frame.size = source * k
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(frame)
	_fill(water, &"gauge_water", entry["tube"], k)
	_fill(mega, &"gauge_gold", entry["groove"], k)
	add_child(life)
	life.setup(self, water, mega, _icon_list)


## A fill strip stretched over a box of the gauge (source px) and scaled to logic px by k.
func _fill(bar: MeterBar, piece: StringName, box: Array, k: float) -> void:
	bar.piece = piece
	bar.key_water = false
	bar.hide_empty = true
	bar.empty_color = &"dark_wood"
	bar.fit_size = Vector2(float(box[2]) - float(box[0]), float(box[3]) - float(box[1])) * k
	bar.position = Vector2(float(box[0]), float(box[1])) * k
	add_child(bar)
	bar.size = bar.fit_size


## The low-O2 alarm: the water brightens and dims, the bubbles go pale and shrink a little, and shiver.
func set_alarm(on: bool) -> void:
	water.set_alarm(on)
	life.set_low(on)
	if _fade != null and _fade.is_valid():
		_fade.kill()
	_fade = create_tween()
	var seconds: float = UiTokens.num("o2_life.low.icon_s")
	_fade.set_parallel(true)
	_fade.tween_property(_icon, ^"modulate", UiTokens.color(&"air_dim") if on else Color.WHITE, seconds)
	_fade.tween_property(_icon, ^"scale", Vector2.ONE * (UiTokens.num("o2_life.low.icon_scale") if on else 1.0), seconds)
