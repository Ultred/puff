class_name Hud
extends CanvasLayer
## The in-run HUD on the sky strip: O2 + Mega top-left, FLOW pips, score and distance plank, pearls, pause float.
## The run scene feeds it with show_state({o2, mega, flow, fever, score, distance, pearls}); o2 and mega are 0..1.
## Low O2 flashes the bar and emits low_o2_changed, which drives the WarnRing round Puff.

signal low_o2_changed(low: bool)
signal pause_pressed

var _low: bool = false

@onready var _root: Control = $Root
@onready var _sky: TextureRect = $Root/Sky
@onready var _o2_board: PlankPanel = $Root/Safe/Row/O2Board
@onready var _o2_line: HBoxContainer = $Root/Safe/Row/O2Board/Meters/O2Line
@onready var _mega_line: HBoxContainer = $Root/Safe/Row/O2Board/Meters/MegaLine
@onready var _o2: MeterBar = $Root/Safe/Row/O2Board/Meters/O2Line/O2Bar
@onready var _mega: MeterBar = $Root/Safe/Row/O2Board/Meters/MegaLine/MegaBar
@onready var _flow_board: PlankPanel = $Root/Safe/Row/FlowBoard
@onready var _flow: FlowPips = $Root/Safe/Row/FlowBoard/FlowPips
@onready var _score_board: PlankPanel = $Root/Safe/Row/ScoreBoard
@onready var _score: Label = $Root/Safe/Row/ScoreBoard/ScoreRow/Score
@onready var _distance: Label = $Root/Safe/Row/ScoreBoard/ScoreRow/Distance
@onready var _pearls: PearlCounter = $Root/Safe/Row/Pearls
@onready var _pause: FloatButton = $Root/Safe/Row/Pause
@onready var _status: StatusWord = $Root/Status


func _ready() -> void:
	_root.theme = PuffTheme.get_theme()
	_build_sky()
	var board_h: float = UiTokens.hud(&"board_h")
	_o2_board.custom_minimum_size = Vector2(UiTokens.hud(&"o2_board_w"), board_h)
	_flow_board.custom_minimum_size = Vector2(UiTokens.hud(&"flow_board_w"), board_h)
	_score_board.custom_minimum_size = Vector2(UiTokens.hud(&"score_board_w"), board_h)
	_pearls.custom_minimum_size = Vector2(UiTokens.hud(&"pearl_board_w"), board_h)
	for row: BoxContainer in [$Root/Safe/Row, _o2_line, _mega_line, $Root/Safe/Row/ScoreBoard/ScoreRow]:
		row.add_theme_constant_override(&"separation", int(UiTokens.size(&"gap")))
	_o2_line.add_child(_o2_label())
	_o2_line.move_child(_o2_line.get_child(-1), 0)
	_mega_line.add_child(UiArt.icon(&"icon_star", UiTokens.size(&"bar_icon")))
	_mega_line.move_child(_mega_line.get_child(-1), 0)
	_pause.pressed.connect(pause_pressed.emit)


## Updates whatever the dictionary holds; missing keys keep their last value.
func show_state(state: Dictionary) -> void:
	if state.has("o2"):
		var o2: float = state["o2"]
		_o2.value = o2
		_set_low(o2 < UiTokens.hud(&"low_o2"))
	if state.has("mega"):
		_mega.value = state["mega"]
	if state.has("flow") or state.has("fever"):
		_flow.set_level(state.get("flow", 0), state.get("fever", false))
	if state.has("score"):
		_score.text = UiFormat.whole(state["score"])
	if state.has("distance"):
		_distance.text = Tuning.data.text("strings.hud.distance_m") % UiFormat.whole(state["distance"])
	if state.has("pearls"):
		_pearls.set_count(state["pearls"])


## Pops a status word (a strings.status key) with its sign's bottom-centre at `at`, in screen space.
func pop_status(key: String, at: Vector2) -> void:
	_status.pop(key, at)


func is_low_o2() -> bool:
	return _low


func _set_low(low: bool) -> void:
	if low == _low:
		return
	_low = low
	_o2.set_alarm(low)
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


func _o2_label() -> Label:
	var label := Label.new()
	label.theme_type_variation = &"HudSmall"
	label.text = Tuning.data.text("strings.hud.o2_label")
	label.custom_minimum_size.x = UiTokens.size(&"bar_icon")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label
