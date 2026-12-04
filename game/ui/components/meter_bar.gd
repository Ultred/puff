class_name MeterBar
extends ProgressBar
## A HUD meter: O2 (water fill, ticks) or Mega (thin gold). Value is 0..1. The alarm flashes the fill red.

static var _warn_fill: StyleBoxTexture

@export var bar_style: StringName = PuffTheme.O2_BAR
@export var height_token: StringName = &"o2_bar_h"
@export var segments: int = 0

var _alarm: bool = false
var _clock: float = 0.0
var _ticks: Array[TextureRect] = []


func _ready() -> void:
	theme_type_variation = bar_style
	min_value = 0.0
	max_value = 1.0
	step = 0.0
	show_percentage = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = UiTokens.hud(height_token)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for i: int in range(1, segments):
		var tick: TextureRect = UiArt.icon(&"tick", 0.0)
		tick.size = Vector2(UiTokens.size(&"tick_w"), UiTokens.size(&"tick_h"))
		_ticks.append(tick)
		add_child(tick)
	resized.connect(_place_ticks)
	set_process(false)


func set_alarm(on: bool) -> void:
	if on == _alarm:
		return
	_alarm = on
	_clock = 0.0
	set_process(on)
	if not on:
		remove_theme_stylebox_override(&"fill")


func _process(delta: float) -> void:
	_clock += delta
	var lit: bool = fmod(_clock * UiTokens.motion(&"flash_hz"), 1.0) < 0.5
	if _warn_fill == null:
		_warn_fill = PuffTheme.inset_fill(&"bar_warn")
	if lit:
		add_theme_stylebox_override(&"fill", _warn_fill)
	else:
		remove_theme_stylebox_override(&"fill")


func _place_ticks() -> void:
	var inset: float = UiTokens.num("outline.art")
	var inner: float = size.x - inset * 2.0
	for i: int in _ticks.size():
		var tick: TextureRect = _ticks[i]
		tick.position = Vector2(inset + inner * float(i + 1) / segments - tick.size.x * 0.5, (size.y - tick.size.y) * 0.5)
