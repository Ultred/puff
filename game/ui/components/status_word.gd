class_name StatusWord
extends PlankPanel
## A short word (BOOST!, BONK!) on the kit's small sign that pops up and to the right of Puff, holds briefly, then
## rises away. One word at a time: a new word replaces the one showing, and the same word isn't shown again within
## motion.status_repeat_s so a held state doesn't spam it.

var _word := Label.new()
var _tween: Tween
var _last_key: String = ""
var _last_ms: int = -1000000


func _ready() -> void:
	piece = &"sign"
	scale_token = &"small_scale"
	super()
	_word.theme_type_variation = &"StatusLabel"
	add_child(_word)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


## Shows strings.status.<key> with the sign's bottom-left corner at `at` (a point above Puff, in the parent's space),
## moved right by `radius` * sizes.status_right so it clears his body; the sign never reaches below `at`.
func pop(key: String, at: Vector2, radius: float = 0.0) -> void:
	var now: int = Time.get_ticks_msec()
	if key == _last_key and now - _last_ms < UiTokens.motion(&"status_repeat_s") * 1000.0:
		return
	_last_key = key
	_last_ms = now
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_word.text = Tuning.data.text("strings.status." + key)
	custom_minimum_size.y = UiTokens.size(&"status_h")
	size = get_combined_minimum_size()
	var gap: float = UiTokens.size(&"status_gap")
	position = at + Vector2(radius * UiTokens.size(&"status_right") + gap, -size.y - gap)
	pivot_offset = Vector2(0.0, size.y)
	rotation = deg_to_rad(UiTokens.size(&"status_tilt_deg"))
	modulate.a = 1.0
	show()
	_tween = UiMotion.pop(self, 0.0, UiTokens.motion(&"pop_in_s"), pivot_offset)
	_tween.tween_interval(UiTokens.motion(&"pop_hold_s"))
	var rise: float = position.y - UiTokens.motion(&"pop_rise_px")
	_tween.tween_property(self, ^"position:y", rise, UiTokens.motion(&"pop_out_s")).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(self, ^"modulate:a", 0.0, UiTokens.motion(&"pop_out_s"))
	_tween.tween_callback(hide)
