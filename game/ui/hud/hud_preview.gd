extends Control
## Shows the HUD over a stand-in reef with fake values that move, so its look and motion can be checked on the PC.
## O2 drains into the low zone to show the flash and the ring; status words pop over the stand-in Puff.

const PUFF_RADIUS := 30.0
const STATUS_KEYS: Array[String] = ["boost", "bonk", "fast", "shield"]

var _t: float = 0.0
var _word: int = 0

@onready var _hud: Hud = $Hud
@onready var _ring: WarnRing = $WarnRing


func _ready() -> void:
	_hud.low_o2_changed.connect(_ring.set_active)
	_ring.place(_puff_at(), PUFF_RADIUS)
	var low: bool = OS.get_cmdline_user_args().has("--low")
	var long: bool = OS.get_cmdline_user_args().has("--long")
	_hud.show_state({"o2": 0.18 if low else 0.64, "mega": 0.42, "flow": 3, "fever": false,
		"score": 250000 if long else 12340, "distance": 4200 if long else 846, "pearls": 999 if long else 125})
	_hud.pop_status(STATUS_KEYS[0], _puff_at(), PUFF_RADIUS)
	Screenshot.capture_if_asked(self, 30)


func _process(delta: float) -> void:
	_t += delta
	if OS.get_cmdline_user_args().size() > 0:
		return
	var o2: float = 0.5 + 0.48 * cos(_t * 0.5)
	_hud.show_state({"o2": o2, "mega": fmod(_t * 0.1, 1.0), "flow": int(_t) % 6, "fever": int(_t) % 6 == 5,
		"score": int(_t * 137.0), "distance": int(_t * 12.0), "pearls": int(_t)})
	if int(_t / 2.0) != _word:
		_word = int(_t / 2.0)
		_hud.pop_status(STATUS_KEYS[_word % STATUS_KEYS.size()], _puff_at(), PUFF_RADIUS)


func _draw() -> void:
	var view: Vector2 = get_viewport_rect().size
	var surface: float = Tuning.data.num("field.surface_y")
	draw_rect(Rect2(0.0, surface, view.x, view.y - surface), UiTokens.color(&"water"))
	draw_rect(Rect2(0.0, Tuning.data.num("field.floor_y"), view.x, view.y), UiTokens.color(&"plank_light"))
	draw_circle(_puff_at(), PUFF_RADIUS, UiTokens.color(&"yellow"))
	draw_arc(_puff_at(), PUFF_RADIUS, 0.0, TAU, 48, UiTokens.color(&"ink"), UiTokens.num("outline.art"), true)


func _puff_at() -> Vector2:
	return Vector2(Tuning.data.num("field.puff_x"), Tuning.data.num("puff.swim.start_y"))
