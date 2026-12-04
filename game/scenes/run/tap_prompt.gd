class_name TapPrompt
extends Label
## Placeholder full-screen line ("Paused", the run's end) that waits for a fresh tap, click or key, let go,
## then emits tapped.

signal tapped

# Thumbs still held when it opens must lift first, so the press that ended a run never restarts it.
var _armed: bool = false


func _ready() -> void:
	theme = PuffTheme.get_theme()
	var back := StyleBoxFlat.new()
	back.bg_color = UiTokens.color(&"shadow")
	add_theme_stylebox_override(&"normal", back)


func open(line: String) -> void:
	text = line
	_armed = false
	show()


func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventScreenTouch or event is InputEventKey):
		return
	if event.is_echo():
		return
	if event.is_pressed():
		_armed = true
	elif _armed:
		hide()
		tapped.emit()
