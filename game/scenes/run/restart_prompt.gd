class_name RestartPrompt
extends Label
## The placeholder end-of-run line ("Fainted — tap to restart"); a fresh tap, let go, starts the next run.

signal restart

# Thumbs still held when the run ends must lift first, so the press that ends a run never restarts it.
var _armed: bool = false


func show_end(cause: StringName) -> void:
	text = Tuning.data.text("strings.over." + cause)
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
		restart.emit()
