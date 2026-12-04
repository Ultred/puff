class_name Hud
extends CanvasLayer
## The in-run HUD on the sky strip, built from the ChatGPT UI kit (the same pieces as the menus): the buoy with the
## O2 bar (water revealed by amount) and the gold Mega bar top-left, FLOW pips on a sign, the score and distance plank,
## the pearl on a sign and the round pause button. Numbers are real text on top.
## The run scene feeds it with show_state({o2, mega, flow, fever, score, distance, pearls}); o2 and mega are 0..1.
## Low O2 flashes the water and emits low_o2_changed, which drives the WarnRing round Puff.

signal low_o2_changed(low: bool)
signal pause_pressed

var _low: bool = false

@onready var _root: Control = $Root
@onready var _sky: TextureRect = $Root/Sky
@onready var _o2_board: O2Board = $Root/Safe/Row/O2Board
@onready var _flow: FlowPips = $Root/Safe/Row/FlowBoard/FlowPips
@onready var _score_board: PlankPanel = $Root/Safe/Row/ScoreBoard
@onready var _score: Label = $Root/Safe/Row/ScoreBoard/ScoreRow/Score
@onready var _distance: Label = $Root/Safe/Row/ScoreBoard/ScoreRow/Distance
@onready var _pearls: PearlCounter = $Root/Safe/Row/Pearls
@onready var _pause: RoundButton = $Root/Safe/Row/Pause
@onready var _status: StatusWord = $Root/Status


func _ready() -> void:
	_root.theme = PuffTheme.get_theme()
	_build_sky()
	var gap: int = int(UiTokens.size(&"gap"))
	$Root/Safe/Row.add_theme_constant_override(&"separation", gap)
	$Root/Safe/Row/ScoreBoard/ScoreRow.add_theme_constant_override(&"separation", gap)
	for board: Control in [$Root/Safe/Row/FlowBoard, _score_board, _pearls]:
		board.custom_minimum_size.y = UiTokens.hud(&"board_h")
	_pause.pressed.connect(pause_pressed.emit)


## Updates whatever the dictionary holds; missing keys keep their last value.
func show_state(state: Dictionary) -> void:
	if state.has("o2"):
		var o2: float = state["o2"]
		_o2_board.water.value = o2
		_set_low(o2 < UiTokens.hud(&"low_o2"))
	if state.has("mega"):
		_o2_board.mega.value = state["mega"]
	if state.has("flow") or state.has("fever"):
		_flow.set_level(state.get("flow", 0), state.get("fever", false))
	if state.has("score"):
		_score.text = UiFormat.whole(state["score"])
	if state.has("distance"):
		_distance.text = Tuning.data.text("strings.hud.distance_m") % UiFormat.whole(state["distance"])
	if state.has("pearls"):
		_pearls.set_count(state["pearls"])


## Pops a status word (a strings.status key) up and to the right of `at`, a point above Puff in screen space;
## pass Puff's radius to clear his body by it. The same word isn't repeated within motion.status_repeat_s.
func pop_status(key: String, at: Vector2, radius: float = 0.0) -> void:
	_status.pop(key, at, radius)


func is_low_o2() -> bool:
	return _low


func _set_low(low: bool) -> void:
	if low == _low:
		return
	_low = low
	_o2_board.water.set_alarm(low)
	low_o2_changed.emit(low)


func _build_sky() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, UiTokens.color(&"sky_top"))
	gradient.set_color(1, UiTokens.color(&"sky_bottom"))
	var fill := GradientTexture2D.new()
	fill.gradient = gradient
	fill.fill_to = Vector2(0.0, 1.0)
	_sky.texture = fill
	_sky.offset_bottom = Tuning.data.num("field.surface_y")
