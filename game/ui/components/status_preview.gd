extends Control
## The status words over the three backgrounds they meet in a run (open water, the light sky strip, a busy reef), for
## checking how they read on the PC (not loaded by the game). Each column has its own word over a stand-in Puff.
## Run: godot --path game res://ui/components/status_preview.tscn -- --word=boost --shot=../build/ui/status_boost.png
## (add --top to put Puff near the HUD, where the word goes below-right)

const REEF := ["res://assets/world/shallows/far.png", "res://assets/world/shallows/mid.png"]
const PROPS := ["res://assets/world/shallows/brain_coral.png", "res://assets/world/shallows/sea_fan.png",
	"res://assets/world/shallows/kelp.png"]
const PUFF_RADIUS := 30.0

var _word: String = "boost"
var _top: bool = false


func _ready() -> void:
	theme = PuffTheme.get_theme()
	for arg: String in OS.get_cmdline_user_args():
		_top = _top or arg == "--top"
		if arg.begins_with("--word="):
			_word = arg.trim_prefix("--word=")
	_build_reef()
	var cols: int = 3
	for i: int in cols:
		var word := StatusWord.new()
		add_child(word)
		word.pop(_word, _puff_at(i), PUFF_RADIUS)
	Screenshot.capture_if_asked(self, 24)


func _build_reef() -> void:
	var view: Vector2 = get_viewport_rect().size
	var x0: float = view.x * 2.0 / 3.0
	for i: int in REEF.size():
		var back := TextureRect.new()
		back.texture = load(REEF[i])
		back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		back.position = Vector2(x0, view.y * 0.25 * i)
		back.size = Vector2(view.x - x0, view.y * (1.0 - 0.25 * i))
		back.clip_contents = true
		back.show_behind_parent = true
		add_child(back)
	for i: int in PROPS.size():
		var prop: TextureRect = TextureRect.new()
		prop.texture = load(PROPS[i])
		prop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		prop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		prop.size = Vector2(150.0, 150.0)
		prop.position = Vector2(x0 + 100.0 * i - 20.0, view.y * 0.62 + 40.0 * (i % 2))
		add_child(prop)


func _draw() -> void:
	var view: Vector2 = get_viewport_rect().size
	var w: float = view.x / 3.0
	draw_rect(Rect2(0.0, 0.0, w, view.y), UiTokens.color(&"water"))
	draw_rect(Rect2(w, 0.0, w, view.y), UiTokens.color(&"sky_top"))
	draw_rect(Rect2(w, view.y * 0.5, w, view.y * 0.5), UiTokens.color(&"sky_bottom"))
	for i: int in 3:
		draw_circle(_puff_at(i), PUFF_RADIUS, UiTokens.color(&"yellow"))
		draw_arc(_puff_at(i), PUFF_RADIUS, 0.0, TAU, 48, UiTokens.color(&"ink"), UiTokens.num("outline.art"), true)


func _puff_at(column: int) -> Vector2:
	var view: Vector2 = get_viewport_rect().size
	return Vector2(view.x / 3.0 * (column + 0.3), view.y * (0.14 if _top else 0.55))
