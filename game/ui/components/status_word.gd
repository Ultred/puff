class_name StatusWord
extends PlankPanel
## A short word (BOOST!, BONK!) on a little red sign that pops above Puff, holds, then drops away.
## One word at a time: a new word replaces the one showing.

var _word := Label.new()
var _tween: Tween


func _ready() -> void:
	piece = &"plank_red"
	super()
	_word.theme_type_variation = &"StatusLabel"
	add_child(_word)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


## Shows strings.status.<key> centred above `at` (the bottom-centre of the sign, in the parent's space).
func pop(key: String, at: Vector2) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_word.text = Tuning.data.text("strings.status." + key)
	custom_minimum_size.y = UiTokens.size(&"status_h")
	size = get_combined_minimum_size()
	position = at - Vector2(size.x * 0.5, size.y)
	rotation = deg_to_rad(UiTokens.size(&"status_tilt_deg"))
	modulate.a = 1.0
	show()
	_tween = UiMotion.pop(self, 0.0, UiTokens.motion(&"pop_in_s"))
	_tween.tween_interval(UiTokens.motion(&"pop_hold_s"))
	var drop: float = position.y + UiTokens.motion(&"pop_drop_px")
	_tween.tween_property(self, ^"position:y", drop, UiTokens.motion(&"pop_out_s")).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(self, ^"modulate:a", 0.0, UiTokens.motion(&"pop_out_s"))
	_tween.tween_callback(hide)
