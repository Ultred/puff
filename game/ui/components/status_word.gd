class_name StatusWord
extends Label
## A short word (BOOST!, BONK!) as text only: Titan One in the word's colour with the thick ink outline and a soft
## shadow (StatusLabel), tilted per word (theme.status.words). It pops up and to the right of Puff with a little
## overshoot, wobbles through its hold, then rises and fades. One word at a time: a new word replaces the one
## showing, and the same word isn't shown again within motion.status_repeat_s so a held state doesn't spam it.

var _tween: Tween
var _last_key: String = ""
var _last_ms: int = -1000000


func _ready() -> void:
	theme_type_variation = &"StatusLabel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


## Shows strings.status.<key> with the word's bottom-left corner at `at` (a point above Puff, in the parent's space),
## moved right by `radius` * sizes.status_right so it clears his body; the word never reaches below `at`.
func pop(key: String, at: Vector2, radius: float = 0.0) -> void:
	var now: int = Time.get_ticks_msec()
	if key == _last_key and now - _last_ms < UiTokens.motion(&"status_repeat_s") * 1000.0:
		return
	_last_key = key
	_last_ms = now
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var look: Dictionary = UiTokens.data().table("theme.status.words").get(key,
		UiTokens.data().table("theme.status.default"))
	text = Tuning.data.text("strings.status." + key)
	add_theme_color_override(&"font_color", UiTokens.color(StringName(look["color"])))
	size = get_combined_minimum_size()
	var gap: float = UiTokens.size(&"status_gap")
	position = at + Vector2(radius * UiTokens.size(&"status_right") + gap, -size.y - gap)
	var tilt: float = deg_to_rad(float(look["tilt"]))
	rotation = tilt
	modulate.a = 1.0
	show()
	_tween = UiMotion.pop(self, 0.0, UiTokens.motion(&"pop_in_s"), Vector2(size.x * 0.3, size.y))
	_wobble(tilt)
	var rise: float = position.y - UiTokens.motion(&"pop_rise_px")
	_tween.tween_property(self, ^"position:y", rise, UiTokens.motion(&"pop_out_s")).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(self, ^"modulate:a", 0.0, UiTokens.motion(&"pop_out_s"))
	_tween.tween_callback(hide)


## Rocks the word either side of its tilt through the hold, each swing smaller, settling on the tilt.
func _wobble(tilt: float) -> void:
	var swings: int = int(UiTokens.motion(&"status_wobble_n"))
	var step: float = UiTokens.motion(&"pop_hold_s") / (swings + 1)
	var amp: float = deg_to_rad(UiTokens.motion(&"status_wobble_deg"))
	for i: int in swings:
		var side: float = 1.0 if i % 2 == 0 else -1.0
		_tween.tween_property(self, ^"rotation", tilt + side * amp * (1.0 - float(i) / swings), step) \
			.set_trans(Tween.TRANS_SINE)
	_tween.tween_property(self, ^"rotation", tilt, step).set_trans(Tween.TRANS_SINE)
