class_name FlowPips
extends HBoxContainer
## FLOW as pips, not a number: the label then one pip per level, lit up to the level, gold in FEVER.

var _pips: Array[TextureRect] = []
var _level: int = 0
var _fever: bool = false


func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override(&"separation", int(UiTokens.size(&"gap")))
	var label := Label.new()
	label.theme_type_variation = &"HudLabel"
	label.text = Tuning.data.text("strings.hud.flow_label")
	add_child(label)
	for i: int in int(UiTokens.hud(&"flow_pips")):
		var pip: TextureRect = UiArt.icon(&"pip_off", UiTokens.size(&"pip"))
		_pips.append(pip)
		add_child(pip)


func set_level(level: int, fever: bool) -> void:
	if level == _level and fever == _fever:
		return
	for i: int in _pips.size():
		var piece: StringName = &"pip_off"
		if i < level:
			piece = &"pip_fever" if fever else &"pip_on"
		_pips[i].texture = UiArt.texture(piece)
	if level > _level and level <= _pips.size():
		UiMotion.pop(_pips[level - 1], UiTokens.motion(&"pip_pop_scale"), UiTokens.motion(&"pip_pop_s"))
	_level = level
	_fever = fever
