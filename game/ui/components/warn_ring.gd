class_name WarnRing
extends TextureRect
## The low-O2 signal round Puff: a red ring that pulses while active. The run scene places it on Puff;
## the HUD's low_o2_changed signal turns it on and off. No full-screen tint.

var _clock: float = 0.0


func _ready() -> void:
	texture = UiArt.texture(&"ring_warn")
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_active(false)


## Centres the ring on `center`, sized to sit just outside a body of `radius`.
func place(center: Vector2, radius: float) -> void:
	var side: float = maxf(UiTokens.size(&"ring"), radius * 2.0 + UiTokens.size(&"pad") * 2.0)
	size = Vector2(side, side)
	position = center - size * 0.5


func set_active(on: bool) -> void:
	visible = on
	set_process(on)
	_clock = 0.0


func _process(delta: float) -> void:
	_clock += delta
	var alpha: Array = UiTokens.list("motion.ring_alpha")
	var wave: float = 0.5 - 0.5 * cos(_clock * TAU * UiTokens.motion(&"ring_pulse_hz"))
	modulate.a = lerpf(alpha[0], alpha[1], wave)
