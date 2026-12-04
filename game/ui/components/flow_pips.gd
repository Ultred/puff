class_name FlowPips
extends HBoxContainer
## FLOW as pips, not a number: one kit pip per level, gold lit up to the level and dark after it; in FEVER the lit
## pips glow (a brightness pulse over the art).

@export var pip_token: StringName = &"pip"

var _pips: Array[TextureRect] = []
var _level: int = 0
var _fever: bool = false
var _clock: float = 0.0


func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", int(UiTokens.size(&"gap") * 0.5))
	for i: int in int(UiTokens.hud(&"flow_pips")):
		var pip: TextureRect = UiArt.icon(&"pip_off", UiTokens.size(pip_token))
		_pips.append(pip)
		add_child(pip)
	set_process(false)


func set_level(level: int, fever: bool) -> void:
	if level == _level and fever == _fever:
		return
	for i: int in _pips.size():
		_pips[i].texture = UiArt.texture(&"pip_on" if i < level else &"pip_off")
		_pips[i].self_modulate = Color.WHITE
	if level > _level and level <= _pips.size():
		UiMotion.pop(_pips[level - 1], UiTokens.motion(&"pip_pop_scale"), UiTokens.motion(&"pip_pop_s"))
	_level = level
	_fever = fever
	set_process(fever)


func _process(delta: float) -> void:
	_clock += delta
	var wave: float = 0.5 - 0.5 * cos(_clock * TAU * UiTokens.motion(&"ring_pulse_hz"))
	var glow: float = 1.0 + UiTokens.motion(&"fever_glow") * wave
	for i: int in mini(_level, _pips.size()):
		_pips[i].self_modulate = Color(glow, glow, glow)
