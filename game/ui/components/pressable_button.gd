class_name PressableButton
extends Button
## A button that is a thing you could pick up: its art (the face) presses down like wood on wood and springs back,
## over a shadow copy that stays put. Subclasses only say which art to draw (_make_art).

@export var caption_key: String = ""
@export var caption_style: StringName = &""

var face: Control
var caption := Label.new()


func _ready() -> void:
	theme_type_variation = PuffTheme.BARE_BUTTON
	var shadow: Control = _fill(_make_art())
	shadow.modulate = UiTokens.color(&"shadow")
	shadow.position.y = UiTokens.motion(&"press_px")
	add_child(shadow)
	face = _fill(_make_art())
	add_child(face)
	caption.theme_type_variation = caption_style
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	face.add_child(_fill(caption))
	if caption_key != "":
		set_caption(Tuning.data.text("strings." + caption_key))
	button_down.connect(func() -> void: UiMotion.press(face, 0.0))
	button_up.connect(func() -> void: UiMotion.release(face, 0.0))


func set_caption(value: String) -> void:
	caption.text = value
	update_minimum_size()


func _get_minimum_size() -> Vector2:
	var pad: Vector4 = UiTokens.margins("sizes.plank_content")
	return caption.get_combined_minimum_size() + Vector2(pad.x + pad.z, pad.y + pad.w)


## The art for the face and its shadow; each call makes a new node.
func _make_art() -> Control:
	return UiArt.patch(&"plank_wood")


static func _fill(node: Control) -> Control:
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node
