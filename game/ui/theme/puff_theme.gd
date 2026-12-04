class_name PuffTheme
extends RefCounted
## Builds the Godot Theme from the tokens at runtime (one source: data/theme.json): Label, Button, Panel and
## PanelContainer plus named variations, painted with the kit's planks (UiArt).
## A screen or the HUD sets `theme = PuffTheme.get_theme()`.

const BARE_BUTTON := &"BareButton"
const LABEL_STYLES := {
	&"TitleLabel": [&"display", &"title", &"text"],
	&"SignLabel": [&"display", &"sign", &"text"],
	&"HudNumber": [&"display", &"hud_score", &"text"],
	&"HudSmall": [&"bold", &"hud_small", &"text_small"],
	&"HudLabel": [&"display", &"hud_label", &"text_small"],
	&"StatusLabel": [&"display", &"status", &"text_small"],
}

## Styles drawn over the scene get a soft drop shadow under their outline so they read on any background.
const SHADOWED: Array[StringName] = [&"HudNumber", &"HudSmall", &"HudLabel", &"StatusLabel"]

static var _theme: Theme


static func get_theme() -> Theme:
	if _theme == null:
		_theme = _build()
	return _theme


static func _build() -> Theme:
	var t := Theme.new()
	t.default_font = UiTokens.font(&"body")
	t.default_font_size = UiTokens.type_size(&"body")
	_labels(t)
	_buttons(t)
	_panels(t)
	return t


static func _labels(t: Theme) -> void:
	_text_colors(t, &"Label", UiTokens.outline(&"text_small"))
	for style: StringName in LABEL_STYLES:
		var spec: Array = LABEL_STYLES[style]
		t.set_type_variation(style, &"Label")
		t.set_font(&"font", style, UiTokens.font(spec[0]))
		t.set_font_size(&"font_size", style, UiTokens.type_size(spec[1]))
		t.set_constant(&"outline_size", style, UiTokens.outline(spec[2]))
	for style: StringName in SHADOWED:
		t.set_color(&"font_shadow_color", style, UiTokens.color(&"shadow"))
		t.set_constant(&"shadow_offset_x", style, 0)
		t.set_constant(&"shadow_offset_y", style, UiTokens.outline(&"shadow"))
		t.set_constant(&"shadow_outline_size", style, UiTokens.outline(LABEL_STYLES[style][2]))
	t.set_color(&"font_color", &"HudSmall", UiTokens.color(&"cream_soft"))
	t.set_type_variation(&"InkLabel", &"Label")
	t.set_font(&"font", &"InkLabel", UiTokens.font(&"bold"))
	t.set_color(&"font_color", &"InkLabel", UiTokens.color(&"ink"))
	t.set_constant(&"outline_size", &"InkLabel", 0)


static func _text_colors(t: Theme, type: StringName, outline_size: int) -> void:
	for key: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color"]:
		t.set_color(key, type, UiTokens.color(&"cream"))
	t.set_color(&"font_outline_color", type, UiTokens.color(&"ink"))
	t.set_constant(&"outline_size", type, outline_size)


static func _buttons(t: Theme) -> void:
	_text_colors(t, &"Button", UiTokens.outline(&"text"))
	t.set_font(&"font", &"Button", UiTokens.font(&"bold"))
	t.set_font_size(&"font_size", &"Button", UiTokens.type_size(&"button"))
	var normal: StyleBoxTexture = plank_box(&"sign")
	var pressed: StyleBoxTexture = normal.duplicate()
	pressed.content_margin_top += UiTokens.motion(&"press_px")
	pressed.content_margin_bottom -= UiTokens.motion(&"press_px")
	var disabled: StyleBoxTexture = normal.duplicate()
	disabled.modulate_color = UiTokens.color(&"shadow")
	for state: StringName in [&"normal", &"hover", &"focus"]:
		t.set_stylebox(state, &"Button", normal)
	t.set_stylebox(&"pressed", &"Button", pressed)
	t.set_stylebox(&"hover_pressed", &"Button", pressed)
	t.set_stylebox(&"disabled", &"Button", disabled)
	t.set_type_variation(BARE_BUTTON, &"Button")
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]:
		t.set_stylebox(state, BARE_BUTTON, StyleBoxEmpty.new())


static func _panels(t: Theme) -> void:
	t.set_stylebox(&"panel", &"Panel", plank_box(&"panel"))
	t.set_stylebox(&"panel", &"PanelContainer", plank_box(&"panel"))


## A plank as a stylebox whose content sits inside the plank's padding, at a scale; `inside_nails` keeps the
## content clear of the 9-slice ends (where the nails are) too.
static func plank_box(piece: StringName, scale: Variant = &"scale", inside_nails: bool = false) -> StyleBoxTexture:
	var box: StyleBoxTexture = UiArt.stylebox(piece, scale)
	var pad: Vector4 = UiTokens.margins("sizes.plank_content")
	var ends: Vector4 = UiArt.nine(piece, scale) if inside_nails else Vector4.ZERO
	box.content_margin_left = maxf(pad.x, ends.x)
	box.content_margin_top = pad.y
	box.content_margin_right = maxf(pad.z, ends.z)
	box.content_margin_bottom = pad.w
	return box
