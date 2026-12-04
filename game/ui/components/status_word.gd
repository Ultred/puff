class_name StatusWord
extends Label
## A short word (BOOST!, BONK!) as text only: Titan One in the word's colour with the thick ink outline and a soft
## shadow (StatusLabel), tilted per word (theme.status.words). It pops out beside Puff with a little overshoot,
## wobbles through its hold, then drifts away and fades. One word at a time: a new word replaces the one showing,
## and a word isn't shown again within motion.status_repeat_s of its last showing, so a held state doesn't spam it.

var _tween: Tween
var _shown_ms: Dictionary = {}


func _ready() -> void:
	theme_type_variation = &"StatusLabel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


## Shows strings.status.<key> beside a body centred at `at` with `radius` (Puff, in the parent's space): fully
## above-right of the body's outline (radius * sizes.status_clear, for the spines, plus a gap), or below-right when
## that would reach up into the HUD (hud.status_top); always inside the view.
func pop(key: String, at: Vector2, radius: float = 0.0) -> void:
	var now: int = Time.get_ticks_msec()
	if now - int(_shown_ms.get(key, -1000000)) < UiTokens.motion(&"status_repeat_s") * 1000.0:
		return
	_shown_ms[key] = now
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var look: Dictionary = UiTokens.data().table("theme.status.words").get(key,
		UiTokens.data().table("theme.status.default"))
	text = Tuning.data.text("strings.status." + key)
	add_theme_color_override(&"font_color", UiTokens.color(StringName(look["color"])))
	size = get_combined_minimum_size()
	var below: bool = _place(at, radius)
	var tilt: float = deg_to_rad(float(look["tilt"]))
	rotation = tilt
	modulate.a = 1.0
	show()
	# The corner nearest Puff stays put while the word pops and tilts, so it never swings into her.
	var pivot := Vector2(size.x * UiTokens.size(&"status_pivot_x"), 0.0 if below else size.y)
	_tween = UiMotion.pop(self, 0.0, UiTokens.motion(&"pop_in_s"), pivot)
	_wobble(tilt)
	var drift: float = UiTokens.motion(&"pop_rise_px") * (1.0 if below else -1.0)
	_tween.tween_property(self, ^"position:y", position.y + drift, UiTokens.motion(&"pop_out_s")) \
		.set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(self, ^"modulate:a", 0.0, UiTokens.motion(&"pop_out_s"))
	_tween.tween_callback(hide)


## Puts the word's near corner on the 45-degree point just outside the body, so the whole word lies beyond the
## outline; returns true when it had to go below-right.
func _place(at: Vector2, radius: float) -> bool:
	var off: float = (radius * UiTokens.size(&"status_clear") + UiTokens.size(&"status_gap")) * sqrt(0.5)
	var top: float = UiTokens.hud(&"status_top")
	var below: bool = at.y - off - size.y < top
	position = at + Vector2(off, off if below else -off - size.y)
	var view: Vector2 = get_viewport_rect().size
	var edge: float = UiTokens.hud(&"edge")
	position.x = clampf(position.x, edge, view.x - edge - size.x)
	position.y = clampf(position.y, top, view.y - edge - size.y)
	return below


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
