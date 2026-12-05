class_name RainbowWord
extends Control
## The FEVER word: real text from strings.status.<key>, set letter by letter in the status style (Titan One, the thick
## ink outline) with a rainbow gradient that slides through the letters (rainbow_word.gdshader), the letters bouncing
## in a wave one after another and sparkles twinkling around it. It pops in big with an overshoot once the FLOW bubbles
## have flashed, holds, shrinks to a smaller word under the FLOW pips that keeps shimmering for as long as FEVER
## lasts, then pops out when finish() is called. Numbers: data/theme.json "rainbow".

enum Phase { HIDDEN, WAIT, POP, SHRINK, SMALL, OUT }

const SHADER := preload("res://ui/components/rainbow_word.gdshader")

var _phase: Phase = Phase.HIDDEN
var _t: float = 0.0
var _clock: float = 0.0
var _letters: Array[Label] = []
var _materials: Array[ShaderMaterial] = []
var _sparks: Array[TextureRect] = []
var _cfg: Dictionary
var _scale_now: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


## Whether a status word is drawn as the rainbow one (theme.status.words.<key>.rainbow).
static func is_rainbow(key: String) -> bool:
	return bool(UiTokens.data().table("theme.status.words").get(key, {}).get("rainbow", false))


## Builds strings.status.<key> and starts its pop-in (after the burst delay).
func show_word(key: String) -> void:
	_cfg = UiTokens.data().table("theme")["rainbow"]
	for child: Node in get_children():
		child.queue_free()
	_letters.clear()
	_materials.clear()
	_sparks.clear()
	_build_letters(Tuning.data.text("strings.status." + key))
	_build_sparks()
	_phase = Phase.WAIT
	_t = 0.0
	_clock = 0.0
	hide()


## FEVER is over: the word pops out.
func finish() -> void:
	if _phase == Phase.HIDDEN or _phase == Phase.OUT:
		return
	if _phase == Phase.WAIT:
		_phase = Phase.HIDDEN
		hide()
		return
	_phase = Phase.OUT
	_t = 0.0


func _build_letters(word: String) -> void:
	var proto := Label.new()
	proto.theme_type_variation = &"StatusLabel"
	add_child(proto)
	var font: Font = proto.get_theme_font(&"font")
	var base: int = roundi(proto.get_theme_font_size(&"font_size") * float(_cfg["font_mult"]))
	var outline: int = roundi(proto.get_theme_constant(&"outline_size") * float(_cfg["font_mult"]))
	proto.queue_free()
	var stops := PackedColorArray()
	for hex: Variant in _cfg["stops"]:
		stops.append(Color.html(String(hex)))
	var x: float = 0.0
	for ch: String in word:
		var letter := Label.new()
		letter.theme_type_variation = &"StatusLabel"
		letter.text = ch
		letter.add_theme_font_size_override(&"font_size", base)
		letter.add_theme_constant_override(&"outline_size", outline)
		letter.add_theme_color_override(&"font_color", Color.WHITE)
		letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		mat.set_shader_parameter(&"stops", stops)
		mat.set_shader_parameter(&"count", stops.size())
		mat.set_shader_parameter(&"freq", float(_cfg["freq"]))
		letter.material = mat
		add_child(letter)
		letter.size = letter.get_combined_minimum_size()
		letter.position.x = x
		letter.pivot_offset = letter.size * 0.5
		x += font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, base).x
		_letters.append(letter)
		_materials.append(mat)
	size = Vector2(x, _letters[0].size.y)
	pivot_offset = size * 0.5


func _build_sparks() -> void:
	var art: Texture2D = ArtSprite.texture_of("vfx.sparkles")
	var cfg: Dictionary = _cfg["sparkles"]
	for i: int in int(cfg["count"]):
		var spark := TextureRect.new()
		spark.texture = art
		spark.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		spark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spark.size = Vector2.ONE * float(cfg["size_px"])
		spark.pivot_offset = spark.size * 0.5
		add_child(spark)
		_sparks.append(spark)


func _process(delta: float) -> void:
	if _phase == Phase.HIDDEN:
		return
	_clock += delta
	_t += delta
	var view: Vector2 = get_viewport_rect().size
	var big := Vector2(view.x * 0.5, float(_cfg["big_y"]))
	var small := Vector2(view.x * 0.5, UiTokens.hud(&"status_top") + float(_cfg["small_y"]))
	var centre: Vector2 = big
	match _phase:
		Phase.WAIT:
			if _t >= UiTokens.num("flow_life.fever.flash_s"):
				_phase = Phase.POP
				_t = 0.0
				show()
		Phase.POP:
			var grow: float = UiMotion.back_out(clampf(_t / float(_cfg["pop_s"]), 0.0, 1.0), float(_cfg["overshoot"]))
			_scale_now = float(_cfg["big_scale"]) * grow
			if _t >= float(_cfg["pop_s"]) + float(_cfg["hold_s"]):
				_phase = Phase.SHRINK
				_t = 0.0
		Phase.SHRINK:
			var k: float = smoothstep(0.0, 1.0, clampf(_t / float(_cfg["shrink_s"]), 0.0, 1.0))
			_scale_now = lerpf(float(_cfg["big_scale"]), float(_cfg["small_scale"]), k)
			centre = big.lerp(small, k)
			if _t >= float(_cfg["shrink_s"]):
				_phase = Phase.SMALL
		Phase.SMALL:
			_scale_now = float(_cfg["small_scale"])
			centre = small
		Phase.OUT:
			var u: float = clampf(_t / float(_cfg["out_s"]), 0.0, 1.0)
			_scale_now = lerpf(float(_cfg["small_scale"]), 0.0, u * u)
			centre = small
			modulate.a = 1.0 - u
			if u >= 1.0:
				_phase = Phase.HIDDEN
				hide()
				return
	if _phase != Phase.OUT:
		modulate.a = 1.0
	position = centre - size * 0.5
	scale = Vector2.ONE * _scale_now
	_animate_letters()
	_animate_sparks()


## The gradient slides on, and the letters bounce in a wave, one after another.
func _animate_letters() -> void:
	var wave: Dictionary = _cfg["wave"]
	for i: int in _letters.size():
		var phase: float = _clock * float(wave["hz"]) - float(i) * float(wave["step"])
		var hop: float = maxf(0.0, sin(TAU * phase))
		_letters[i].position.y = -float(wave["amp"]) * hop
		_letters[i].rotation = deg_to_rad(float(wave["tilt_deg"])) * sin(TAU * phase)
		# Each letter starts where the one before it left off, so the colours run on across the word.
		var along: float = _letters[i].position.x * float(_cfg["freq"])
		_materials[i].set_shader_parameter(&"offset", _clock * float(_cfg["speed"]) + along)


func _animate_sparks() -> void:
	var cfg: Dictionary = _cfg["sparkles"]
	var reach: float = lerpf(0.6, 1.0, clampf(_clock / float(_cfg["pop_s"]), 0.0, 1.0))
	for i: int in _sparks.size():
		var angle: float = TAU * (float(i) + 0.31 * float(i % 3)) / float(_sparks.size())
		var ring: float = float(cfg["ring"][i % 2])
		var out := Vector2(cos(angle) * size.x * 0.55, sin(angle) * size.y * 0.7)
		var twinkle: float = 0.5 + 0.5 * sin(TAU * (_clock * float(cfg["hz"]) + float(i) * 0.37))
		_sparks[i].position = size * 0.5 + out * ring * reach - _sparks[i].size * 0.5
		_sparks[i].scale = Vector2.ONE * (0.4 + 0.9 * twinkle)
		_sparks[i].rotation = angle + _clock
		_sparks[i].modulate.a = 0.35 + 0.65 * twinkle
