class_name MeterBar
extends TextureRect
## A meter on the kit's own bar art: the O2 bar (wood board, blue water, ticks) or the thin gold Mega bar.
## meter_fill.gdshader shows the fill by amount over the bar's fill span and tints the rest to the empty colour.
## Value is 0..1. The alarm flashes the water red.

const FILL_SHADER := preload("res://ui/components/meter_fill.gdshader")

@export var piece: StringName = &"bar_o2"
@export var scale_token: StringName = &"hud_scale"
@export var empty_color: StringName = &"track"
@export var key_water: bool = true

var value: float = 1.0:
	set(v):
		value = clampf(v, 0.0, 1.0)
		if _shader != null:
			_shader.set_shader_parameter(&"amount", value)

## Source px per logic px when set before the bar enters the tree (to fit a height or width); else the scale token.
var divisor: float = 0.0
var _shader: ShaderMaterial
var _alarm: bool = false
var _clock: float = 0.0


func _ready() -> void:
	var art_scale: Variant = divisor if divisor > 0.0 else scale_token
	texture = UiArt.texture(piece, art_scale)
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	custom_minimum_size = texture.get_size()
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shader = ShaderMaterial.new()
	_shader.shader = FILL_SHADER
	_shader.set_shader_parameter(&"span", UiArt.fill_span(piece))
	_shader.set_shader_parameter(&"key_water", key_water)
	_shader.set_shader_parameter(&"empty_tint", UiTokens.color(empty_color))
	_shader.set_shader_parameter(&"warn_tint", UiTokens.color(&"warn"))
	material = _shader
	value = value
	set_process(false)


func set_alarm(on: bool) -> void:
	if on == _alarm:
		return
	_alarm = on
	_clock = 0.0
	set_process(on)
	_shader.set_shader_parameter(&"warn", 0.0)


func _process(delta: float) -> void:
	_clock += delta
	var lit: bool = fmod(_clock * UiTokens.motion(&"flash_hz"), 1.0) < 0.5
	_shader.set_shader_parameter(&"warn", 1.0 if lit else 0.0)
