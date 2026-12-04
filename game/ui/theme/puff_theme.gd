class_name PuffTheme
extends RefCounted
## Builds the Godot Theme from the tokens at runtime (one source: data/theme.json): Label, Button, Panel,
## PanelContainer and ProgressBar plus named variations. A screen or the HUD sets `theme = PuffTheme.get_theme()`.

const BARE_BUTTON := &"BareButton"
const O2_BAR := &"O2Bar"
const MEGA_BAR := &"MegaBar"
const LABEL_STYLES := {
	&"TitleLabel": [&"display", &"title", &"text"],
	&"SignLabel": [&"display", &"sign", &"text"],
	&"HudNumber": [&"display", &"hud_score", &"text"],
	&"HudSmall": [&"bold", &"hud_small", &"text_small"],
	&"HudLabel": [&"display", &"hud_label", &"text_small"],
	&"StatusLabel": [&"display", &"status", &"text_small"],
}

static var _theme: Theme


static func get_theme() -> Theme:
	if _theme == null:
		_theme = _build()
	return _theme


## The PanelContainer variation that paints a given plank piece (plank_wood, plank_red, ...).
static func plank_variation(piece: StringName) -> StringName:
	return StringName("Plank_" + piece)


static func _build() -> Theme:
	var t := Theme.new()
	t.default_font = UiTokens.font(&"body")
	t.default_font_size = UiTokens.type_size(&"body")
	_labels(t)
	_buttons(t)
	_panels(t)
	_bars(t)
	return t


static func _labels(t: Theme) -> void:
	_text_colors(t, &"Label", UiTokens.outline(&"text_small"))
	for style: StringName in LABEL_STYLES:
		var spec: Array = LABEL_STYLES[style]
		t.set_type_variation(style, &"Label")
		t.set_font(&"font", style, UiTokens.font(spec[0]))
		t.set_font_size(&"font_size", style, UiTokens.type_size(spec[1]))
		t.set_constant(&"outline_size", style, UiTokens.outline(spec[2]))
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
	var normal: StyleBoxTexture = _plank_box(&"plank_wood")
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
	t.set_stylebox(&"panel", &"Panel", _plank_box(&"plank_wood"))
	t.set_stylebox(&"panel", &"PanelContainer", _plank_box(&"plank_wood"))
	for key: String in UiTokens.data().table("theme.art.nine"):
		if key.begins_with("plank_"):
			var variation: StringName = plank_variation(key)
			t.set_type_variation(variation, &"PanelContainer")
			t.set_stylebox(&"panel", variation, _plank_box(key))


static func _plank_box(piece: StringName) -> StyleBoxTexture:
	var box: StyleBoxTexture = UiArt.stylebox(piece)
	var pad: Vector4 = UiTokens.margins("sizes.plank_content")
	box.content_margin_left = pad.x
	box.content_margin_top = pad.y
	box.content_margin_right = pad.z
	box.content_margin_bottom = pad.w
	return box


static func _bars(t: Theme) -> void:
	_bar(t, &"ProgressBar", &"bar_track", &"bar_water")
	t.set_type_variation(O2_BAR, &"ProgressBar")
	_bar(t, O2_BAR, &"bar_track", &"bar_water")
	t.set_type_variation(MEGA_BAR, &"ProgressBar")
	_bar(t, MEGA_BAR, &"bar_track_thin", &"bar_gold")


## The fill sits inside the track's outline: shrink it by the outline width with negative expand margins.
static func _bar(t: Theme, type: StringName, track: StringName, fill: StringName) -> void:
	t.set_stylebox(&"background", type, UiArt.stylebox(track))
	t.set_stylebox(&"fill", type, inset_fill(fill))
	t.set_font_size(&"font_size", type, UiTokens.type_size(&"small"))


static func inset_fill(piece: StringName) -> StyleBoxTexture:
	var box: StyleBoxTexture = UiArt.stylebox(piece)
	box.set_expand_margin_all(-UiTokens.num("outline.art"))
	return box
