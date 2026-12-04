class_name PlaceholderHud
extends VBoxContainer
## Temporary plain-text readout of the run (O2, Mega, FLOW, speed, distance) until the P1.5 HUD replaces it.

var _o2 := Label.new()
var _mega := Label.new()
var _flow := Label.new()
var _speed := Label.new()
var _distance := Label.new()


func _ready() -> void:
	for label: Label in [_o2, _mega, _flow, _speed, _distance]:
		add_child(label)


func show_puff(puff: PuffModel) -> void:
	_o2.text = _line("o2", puff.oxygen.level)
	if puff.mega.is_active():
		_mega.text = _line("mega", puff.mega.meter)
	else:
		_mega.text = _line("mega_charge", puff.mega.charge)
	_flow.text = _line("fever" if puff.flow.is_fever() else "flow", puff.flow.level)
	_speed.text = _line("speed", puff.speed)
	_distance.text = _line("distance", puff.distance)


func _line(key: String, value: float) -> String:
	return Tuning.data.text("strings.hud." + key) % roundi(value)
