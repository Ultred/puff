extends Control
## Every UI component on one stand-in dock, for checking the look and motion on the PC (not loaded by the game).
## Run: godot --path game res://ui/components/gallery.tscn  (add `-- --shot=../build/ui/gallery.png` to save it)


func _ready() -> void:
	theme = PuffTheme.get_theme()
	var pressed: PlankButton = $Row/Buttons/Pressed
	pressed.set_caption(Tuning.data.text("strings.ui.records"))
	UiMotion.press.call_deferred(pressed.face, 0.0)
	($Row/Buttons/Pearls as PearlCounter).set_count(1250)
	($Row/Bars/Flow as FlowPips).set_level(5, true)
	($Row/Bars/O2 as O2Board).water.value = 0.64
	($Row/Bars/O2 as O2Board).mega.value = 0.42
	($Row/Bars/Low as O2Board).water.value = 0.18
	($Row/Bars/Low as O2Board).mega.value = 0.0
	($Row/Bars/Low as O2Board).water.set_alarm(true)
	Screenshot.capture_if_asked(self, 30)


func _draw() -> void:
	draw_rect(get_viewport_rect(), UiTokens.color(&"water"))
