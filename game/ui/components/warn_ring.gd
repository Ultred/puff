class_name WarnRing
extends Control
## The low-O2 signal round Puff: a pulsing glow ring in the warn colour, an effect over the art (the kit has no
## ring piece). The run scene places it on Puff; the HUD's low_o2_changed signal turns it on and off.

var _clock: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_active(false)


## Centres the ring on `center`, sized to sit just outside a body of `radius`.
func place(center: Vector2, radius: float) -> void:
	var side: float = maxf(UiTokens.size(&"ring"), radius * 2.0 + UiTokens.size(&"pad") * 2.0)
	size = Vector2(side, side)
	position = center - size * 0.5
	queue_redraw()


func set_active(on: bool) -> void:
	visible = on
	set_process(on)
	_clock = 0.0


func _process(delta: float) -> void:
	_clock += delta
	var alpha: Array = UiTokens.list("motion.ring_alpha")
	var wave: float = 0.5 - 0.5 * cos(_clock * TAU * UiTokens.motion(&"ring_pulse_hz"))
	modulate.a = lerpf(alpha[0], alpha[1], wave)


func _draw() -> void:
	var w: float = UiTokens.size(&"ring_w")
	draw_arc(size * 0.5, size.x * 0.5 - w, 0.0, TAU, 64, UiTokens.color(&"warn"), w, true)
