class_name FlowPips
extends HBoxContainer
## FLOW as pips, not a number: the "FLOW" label, then one kit pip per level, gold lit up to the level with a soft glow
## behind it (the same pip, added on itself), and the dark pip dimmed after it. In FEVER the glow pulses.

@export var pip_token: StringName = &"pip"

var _pips: Array[TextureRect] = []
var _glows: Array[TextureRect] = []
var _level: int = 0
var _fever: bool = false
var _clock: float = 0.0


func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", int(UiTokens.size(&"gap") * 0.5))
	var label := Label.new()
	label.theme_type_variation = &"HudLabel"
	label.text = Tuning.data.text("strings.hud.flow_label")
	add_child(label)
	var side: float = UiTokens.size(pip_token)
	var glow_side: float = side * UiTokens.size(&"pip_glow_scale")
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for i: int in int(UiTokens.hud(&"flow_pips")):
		var pip: TextureRect = UiArt.icon(&"pip_off", side)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var glow: TextureRect = UiArt.icon(&"pip_on", glow_side)
		glow.size = Vector2(glow_side, glow_side)
		glow.position = Vector2.ONE * (side - glow_side) * 0.5
		glow.material = add
		glow.show_behind_parent = true
		pip.add_child(glow)
		_pips.append(pip)
		_glows.append(glow)
		add_child(pip)
	_show(0)
	set_process(false)


func set_level(level: int, fever: bool) -> void:
	if level == _level and fever == _fever:
		return
	_show(level)
	if level > _level and level <= _pips.size():
		UiMotion.pop(_pips[level - 1], UiTokens.motion(&"pip_pop_scale"), UiTokens.motion(&"pip_pop_s"))
	_level = level
	_fever = fever
	set_process(fever)


func _show(level: int) -> void:
	for i: int in _pips.size():
		var lit: bool = i < level
		_pips[i].texture = UiArt.texture(&"pip_on" if lit else &"pip_off")
		_pips[i].self_modulate = Color(1.0, 1.0, 1.0, 1.0 if lit else UiTokens.size(&"pip_dim"))
		_glows[i].visible = lit
		_glows[i].modulate.a = UiTokens.size(&"pip_glow_alpha")


func _process(delta: float) -> void:
	_clock += delta
	var wave: float = 0.5 - 0.5 * cos(_clock * TAU * UiTokens.motion(&"ring_pulse_hz"))
	for glow: TextureRect in _glows:
		glow.modulate.a = UiTokens.size(&"pip_glow_alpha") * (1.0 + UiTokens.motion(&"fever_glow") * 2.0 * wave)
