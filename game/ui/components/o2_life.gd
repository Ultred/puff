class_name O2Life
extends Node
## The life of the HUD O2 board (data/theme.json "o2_life"), reading only what the bars report: a hit (the water
## dropped, or a hit word popped) shakes the board and flashes the water white; a gulp bounces the water bar and
## sparkles at the fill's edge; a few tiny bubbles rise inside the fill, clipped to it; low O2 shivers the bubble icon;
## an almost full Mega bar pulses and glows; a full one pops and sparkles. Everything is timers in _process, so
## effects retrigger cleanly.

var _board: Control
var _water: MeterBar
var _mega: MeterBar
var _icons: Array[TextureRect] = []
var _rest: Dictionary = {}
var _clip := Control.new()
var _bubbles: Array[TextureRect] = []
var _shake_t: float = 1.0e9
var _board_rest := Vector2.ZERO
var _bounce_t: float = 1.0e9
var _pop_t: float = 1.0e9
var _low: bool = false
var _ready: bool = false
var _clock: float = 0.0
var _spark: Texture2D


func setup(board: Control, water: MeterBar, mega: MeterBar, icons: Array[TextureRect]) -> void:
	_board = board
	_water = water
	_mega = mega
	_icons = icons
	for icon: TextureRect in icons:
		_rest[icon] = icon.position
		icon.pivot_offset = icon.size * 0.5
	_spark = ArtSprite.texture_of("vfx.sparkles")
	_mega.glow_base = UiTokens.num("o2_life.mega.glow")
	_water.dropped.connect(func(_amount: float) -> void: hit())
	_water.gained.connect(_gulp)
	_mega.filled.connect(_full)
	_build_bubbles()


## A hit: the board shakes and the water flashes white.
func hit() -> void:
	if _shake_t >= UiTokens.num("o2_life.shake_s"):
		_board_rest = _board.position
	_shake_t = 0.0
	_water.flash_hit()


func set_low(on: bool) -> void:
	_low = on
	if not on:
		for icon: TextureRect in _icons:
			icon.position = _rest[icon]
			icon.rotation = 0.0


## The Mega meter is almost full: the bar breathes and glows warmer until Mega starts.
func set_ready(on: bool) -> void:
	_ready = on
	_mega.glow_base = UiTokens.num("o2_life.mega.glow") + (UiTokens.num("o2_life.mega.ready_glow") if on else 0.0)


## boost: 0 at run speed, 1 at full boost; the water sloshes more the faster Puff goes.
func set_boost(boost: float) -> void:
	var calm: float = UiTokens.num("o2_life.slosh_idle")
	_water.slosh_target = lerpf(calm, UiTokens.num("o2_life.slosh_boost"), clampf(boost, 0.0, 1.0))


func _process(delta: float) -> void:
	_clock += delta
	_shake(delta)
	_springs(delta)
	_shiver()
	_rise_bubbles()


func _shake(delta: float) -> void:
	var length: float = UiTokens.num("o2_life.shake_s")
	if _shake_t >= length:
		return
	_shake_t += delta
	if _shake_t >= length:
		_board.position = _board_rest
		return
	var k: float = 1.0 - _shake_t / length
	var phase: float = TAU * _shake_t * UiTokens.num("o2_life.shake_hz")
	_board.position = _board_rest + Vector2(sin(phase), 0.6 * cos(phase * 1.31)) * UiTokens.num("o2_life.shake_px") * k * k


# A small scale bounce with overshoot: out, back past rest, then settled.
func _springs(delta: float) -> void:
	_bounce_t += delta
	_pulse_scale(_board, _bounce_t, UiTokens.num("o2_life.bounce_s"), UiTokens.num("o2_life.bounce_scale"))
	_pop_t += delta
	_pulse_scale(_mega, _pop_t, UiTokens.num("o2_life.mega.pop_s"), UiTokens.num("o2_life.mega.pop_scale"))
	if _ready and _pop_t >= UiTokens.num("o2_life.mega.pop_s"):
		var wave: float = 0.5 - 0.5 * cos(TAU * UiTokens.num("o2_life.mega.ready_hz") * _clock)
		_mega.scale = Vector2.ONE * (1.0 + UiTokens.num("o2_life.mega.ready_scale") * wave)


func _pulse_scale(bar: Control, t: float, length: float, amount: float) -> void:
	bar.pivot_offset = bar.size * 0.5
	var u: float = clampf(t / length, 0.0, 1.0)
	bar.scale = Vector2.ONE * (1.0 + amount * (1.0 - u) * (1.0 - u) * sin(TAU * 1.25 * u))


func _shiver() -> void:
	if not _low:
		return
	var phase: float = TAU * _clock * UiTokens.num("o2_life.low.shiver_hz")
	for icon: TextureRect in _icons:
		icon.position = _rest[icon] + Vector2(sin(phase), cos(phase * 1.3)) * UiTokens.num("o2_life.low.shiver_px")
		icon.rotation = deg_to_rad(sin(phase * 0.7) * UiTokens.num("o2_life.low.shiver_deg"))


func _gulp(_amount: float) -> void:
	_bounce_t = 0.0
	_water.flash_glow()
	var cfg: Dictionary = UiTokens.data().table("theme")["o2_life"]["gulp_sparkles"]
	var edge := Vector2(_water.edge_x(true), _water.size.y * 0.5)
	_burst(_water, edge, cfg["count"], cfg["spark_px"], cfg["reach_px"], cfg["s"])


func _full() -> void:
	_pop_t = 0.0
	var cfg: Dictionary = UiTokens.data().table("theme")["o2_life"]["mega"]
	_burst(_mega, _mega.size * 0.5, cfg["sparkles"], cfg["spark_px"], cfg["spark_reach_px"], cfg["spark_s"])


## Sparkles flying out from `at` (in `bar`'s own px) and fading.
func _burst(bar: Control, at: Vector2, count: int, side: float, reach: float, seconds: float) -> void:
	for i: int in count:
		var spark := TextureRect.new()
		spark.texture = _spark
		spark.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		spark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spark.size = Vector2.ONE * side
		spark.pivot_offset = spark.size * 0.5
		spark.position = at - spark.size * 0.5
		bar.add_child(spark)
		var angle: float = TAU * (float(i) + 0.37 * float(i % 2)) / float(count)
		var tween: Tween = spark.create_tween().set_parallel(true)
		tween.tween_property(spark, ^"position", spark.position + Vector2.from_angle(angle) * reach, seconds)\
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tween.tween_property(spark, ^"modulate:a", 0.0, seconds)
		tween.tween_property(spark, ^"scale", Vector2.ONE * 1.4, seconds)
		tween.chain().tween_callback(spark.queue_free)


func _build_bubbles() -> void:
	var cfg: Dictionary = UiTokens.data().table("theme")["o2_life"]["bubbles"]
	var art: Texture2D = ArtSprite.texture_of("pickups.bubbles")
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_water.add_child(_clip)
	var count: int = int(cfg["count"])
	for i: int in count:
		var b := TextureRect.new()
		b.texture = art
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var side: float = lerpf(float(cfg["size_px"][0]), float(cfg["size_px"][1]), fposmod(float(i) * 0.618, 1.0))
		b.size = Vector2.ONE * side
		# Spread across the full fill and out of step with each other, from the bubble's index alone.
		b.set_meta(&"x", (float(i) + 0.5 * fposmod(float(i) * 0.37, 1.0) + 0.25) / float(count))
		# Some hug the water's edge instead (their x is how far behind it).
		b.set_meta(&"edge", i < int(cfg["edge_count"]))
		b.set_meta(&"period", lerpf(float(cfg["rise_s"][0]), float(cfg["rise_s"][1]), fposmod(float(i) * 0.71, 1.0)))
		b.set_meta(&"phase", fposmod(float(i) * 0.43, 1.0))
		_clip.add_child(b)
		_bubbles.append(b)


func _rise_bubbles() -> void:
	var cfg: Dictionary = UiTokens.data().table("theme")["o2_life"]["bubbles"]
	var band: Array = UiTokens.list("o2_life.band")
	var height: float = _water.size.y
	var start: float = _water.fill_start_x()
	var full: float = _water.size.x * UiArt.fill_span(_water.piece).y - start
	_clip.position = Vector2(start, height * float(band[0]))
	_clip.size = Vector2(maxf(_water.edge_x() - start, 0.0), height * (float(band[1]) - float(band[0])))
	for b: TextureRect in _bubbles:
		var u: float = fposmod(_clock / float(b.get_meta(&"period")) + float(b.get_meta(&"phase")), 1.0)
		var sway: float = sin(u * TAU * 2.0 + float(b.get_meta(&"phase")) * TAU) * float(cfg["sway_px"])
		var x: float = float(b.get_meta(&"x")) * full + sway
		if b.get_meta(&"edge"):
			x = _clip.size.x - float(cfg["edge_px"]) * (0.2 + float(b.get_meta(&"x"))) + sway
		b.position = Vector2(x, lerpf(_clip.size.y, -b.size.y, u))
		b.modulate.a = sin(PI * u) * float(cfg["alpha"])
