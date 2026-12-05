class_name Hud
extends CanvasLayer
## The in-run HUD over the top of the scene, built from the ChatGPT UI kit (the same pieces as the menus): the
## bubbles and the O2 bar (water revealed by amount) with the star and gold Mega bar under it top-left, FLOW pips in
## the middle, then the score and distance and the pearl count as clean text (no boards), and the round pause button.
## Everything sits on one row of hud.board_h inside the safe area, over a soft shade that lifts it off the scene.
## The run scene feeds it with show_state({o2, mega, mega_ready, flow, fever, score, distance, pearls, boost});
## o2, mega and boost are 0..1; mega_ready (the Mega meter almost full) makes the Mega bar pulse.
## Low O2 flashes the water and emits low_o2_changed, which drives the calm navy edge (AlarmVignette).

signal low_o2_changed(low: bool)
signal pause_pressed

var _low: bool = false
var _rainbow := RainbowWord.new()
var _flight := PearlFlight.new()
var _digits: int = 0

@onready var _root: Control = $Root
@onready var _shade: TextureRect = $Root/Shade
@onready var _row: HBoxContainer = $Root/Safe/Row
@onready var _o2_board: O2Board = $Root/Safe/Row/O2Board
@onready var _flow: FlowPips = $Root/Safe/Row/FlowPips
@onready var _score_row: HBoxContainer = $Root/Safe/Row/ScoreRow
@onready var _score: Label = $Root/Safe/Row/ScoreRow/Score
@onready var _distance: Label = $Root/Safe/Row/ScoreRow/Distance
@onready var _pearls: PearlCounter = $Root/Safe/Row/Pearls
@onready var _pause: RoundButton = $Root/Safe/Row/Pause
@onready var _status: StatusWord = $Root/Status


func _ready() -> void:
	_root.theme = PuffTheme.get_theme()
	_build_shade()
	var gap: float = UiTokens.hud(&"gap")
	var board_h: float = UiTokens.hud(&"board_h")
	_row.add_theme_constant_override(&"separation", int(gap))
	_score_row.add_theme_constant_override(&"separation", int(UiTokens.size(&"gap_tight")))
	for item: Control in [_flow, _score_row, _pearls]:
		item.custom_minimum_size.y = board_h
	_score.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_distance.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_distance.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_set_number_size(UiTokens.type_size(&"hud_score"))
	_pause.pressed.connect(pause_pressed.emit)
	_root.add_child(_rainbow)
	_flight.counter = _pearls
	_root.add_child(_flight)


## Updates whatever the dictionary holds; missing keys keep their last value.
func show_state(state: Dictionary) -> void:
	if state.has("o2"):
		var o2: float = state["o2"]
		_o2_board.water.value = o2
		_set_low(o2 < UiTokens.hud(&"low_o2"))
	if state.has("mega"):
		_o2_board.mega.value = state["mega"]
	if state.has("mega_ready"):
		_o2_board.life.set_ready(state["mega_ready"])
	if state.has("boost"):
		_o2_board.life.set_boost(state["boost"])
	if state.has("fever") and not state["fever"]:
		_rainbow.finish()
	if state.has("flow") or state.has("fever"):
		_flow.set_level(state.get("flow", 0), state.get("fever", false))
	if state.has("score"):
		_score.text = UiFormat.whole(state["score"])
	if state.has("distance"):
		_distance.text = Tuning.data.text("strings.hud.distance_m") % UiFormat.whole(state["distance"])
	if state.has("pearls"):
		_pearls.set_count(maxi(0, int(state["pearls"]) - _flight.pending()))
	var digits: int = _score.text.length() + _distance.text.length() + _pearls.count_text().length()
	if digits != _digits:
		_digits = digits
		_fit_numbers()


## A pearl was taken: the counter waits for its icon (reserve_pearl), which then flies in from `at` (canvas px).
func reserve_pearl() -> void:
	_flight.reserve()


func fly_pearl(at: Vector2) -> void:
	_flight.launch(at)


## A new run: no icons in flight, nothing held back.
func clear_flights() -> void:
	_flight.clear()


## The air gauge gives a short pulse (bubbles swallowed).
func pulse_air() -> void:
	_o2_board.life.pulse()


## Pops a status word (a strings.status key) beside Puff: `at` is her centre in screen space and `radius` her body
## radius; the word lands fully above-right of her (below-right near the top). A word isn't repeated within
## motion.status_repeat_s of its last showing.
func pop_status(key: String, at: Vector2, radius: float = 0.0) -> void:
	if UiTokens.list("o2_life.hit_words").has(key):
		_o2_board.life.hit()
	if RainbowWord.is_rainbow(key):
		_rainbow.show_word(key)
		return
	_status.pop(key, at, radius)


## Shrinks the score and pearl numbers (down to type.hud_score_min) until the row fits inside the safe area, so
## 250,000 / 4,200 m / 999 still fit a 960-wide screen; grows them back when the numbers get shorter.
func _fit_numbers() -> void:
	var safe: MarginContainer = $Root/Safe
	var room: float = safe.size.x - safe.get_theme_constant(&"margin_left") - safe.get_theme_constant(&"margin_right")
	var font_size: int = UiTokens.type_size(&"hud_score")
	_set_number_size(font_size)
	while _row.get_combined_minimum_size().x > room and font_size > UiTokens.type_size(&"hud_score_min"):
		font_size -= 2
		_set_number_size(font_size)


## Sets the score and pearl numbers' size and keeps the distance on the score's baseline (bottom-aligned, lifted by
## the difference in the two fonts' descent).
func _set_number_size(font_size: int) -> void:
	_score.add_theme_font_size_override(&"font_size", font_size)
	_pearls.set_number_size(font_size)
	var big: Font = _score.get_theme_font(&"font")
	var small: Font = _distance.get_theme_font(&"font")
	var small_size: int = _distance.get_theme_font_size(&"font_size")
	var board_h: float = UiTokens.hud(&"board_h")
	var baseline: float = (board_h + big.get_ascent(font_size) - big.get_descent(font_size)) * 0.5
	_distance.custom_minimum_size.y = baseline + small.get_descent(small_size)


func _set_low(low: bool) -> void:
	if low == _low:
		return
	_low = low
	_o2_board.set_alarm(low)
	low_o2_changed.emit(low)


func _build_shade() -> void:
	var clear: Color = UiTokens.color(&"hud_shade")
	clear.a = 0.0
	_shade.texture = _vertical(UiTokens.color(&"hud_shade"), clear)
	_shade.offset_bottom = UiTokens.hud(&"edge") + UiTokens.hud(&"board_h") + UiTokens.hud(&"shade_extra")


static func _vertical(top: Color, bottom: Color) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, top)
	gradient.set_color(1, bottom)
	var fill := GradientTexture2D.new()
	fill.gradient = gradient
	fill.fill_to = Vector2(0.0, 1.0)
	return fill
