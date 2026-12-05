class_name MeterBar
extends TextureRect
## A meter on the kit's own bar art: the O2 bar (wood board, blue water, ticks) or the thin gold Mega bar.
## meter_fill.gdshader shows the fill by amount over the bar's fill span and tints the rest to the empty colour.
## Value is 0..1 (the target): a drop snaps the fill and leaves a lighter ghost chunk that catches up after a moment,
## a rise eases the fill up. The alarm pulses the water red softly; flash_hit() flashes it, flash_glow() brightens
## the fill's edge, slosh_target sets how much the water's edge wobbles. Numbers: data/theme.json "o2_life".

## The value dropped / rose by `amount` (a share of the bar), enough to be a hit / a gulp.
signal dropped(amount: float)
signal gained(amount: float)
## The value reached the full mark (o2_life.mega.full_at) from below.
signal filled

const FILL_SHADER := preload("res://ui/components/meter_fill.gdshader")

@export var piece: StringName = &"bar_o2"
@export var scale_token: StringName = &"hud_scale"
@export var empty_color: StringName = &"track"
@export var key_water: bool = true
## A fill strip drawn over a dark tube: its empty part is left clear instead of tinted.
@export var hide_empty: bool = false

var value: float:
	get:
		return _target
	set(v):
		_change(clampf(v, 0.0, 1.0))

## When set before the bar enters the tree, the logic px box the piece is stretched to (a fill strip over its tube).
var fit_size := Vector2.ZERO
## Source px per logic px when set before the bar enters the tree (to fit a height or width); else the scale token.
var divisor: float = 0.0
## How much the fill's edge wobbles (a share of the bar's width); eased toward the target.
var slosh_target: float = 0.0
## A steady soft glow on the fill (0 none), for the Mega bar.
var glow_base: float = 0.0
var _shader: ShaderMaterial
var _target: float = 1.0
var _alarm: bool = false
var _clock: float = 0.0
var _shown: float = 1.0
var _ghost: float = 1.0
var _hold: float = 0.0
var _flash: float = 0.0
var _glow: float = 0.0
var _slosh: float = 0.0


func _ready() -> void:
	var art_scale: Variant = divisor if divisor > 0.0 else scale_token
	texture = UiArt.texture(piece, art_scale)
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	custom_minimum_size = texture.get_size()
	if fit_size != Vector2.ZERO:
		texture = UiArt.texture(piece, float(UiArt.entry(piece)["size"][0]) / fit_size.x)
		stretch_mode = TextureRect.STRETCH_SCALE
		custom_minimum_size = fit_size
		size = fit_size
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shader = ShaderMaterial.new()
	_shader.shader = FILL_SHADER
	_shader.set_shader_parameter(&"span", UiArt.fill_span(piece))
	_shader.set_shader_parameter(&"key_water", key_water)
	_shader.set_shader_parameter(&"hide_empty", hide_empty)
	_shader.set_shader_parameter(&"empty_tint", UiTokens.color(empty_color))
	_shader.set_shader_parameter(&"warn_tint", UiTokens.color(&"warn"))
	_shader.set_shader_parameter(&"ghost_lighten", UiTokens.num("o2_life.ghost_lighten"))
	_shader.set_shader_parameter(&"glow_width", UiTokens.num("o2_life.glow_width"))
	_shader.set_shader_parameter(&"slosh_speed", UiTokens.num("o2_life.slosh_speed"))
	material = _shader
	_shown = value
	_ghost = value
	_show()


func set_alarm(on: bool) -> void:
	_alarm = on
	_clock = 0.0


## A quick red flash on the water (a hit).
func flash_hit() -> void:
	_flash = UiTokens.num("o2_life.flash_amount")


## A bright edge on the fill that fades (air gained).
func flash_glow() -> void:
	_glow = UiTokens.num("o2_life.glow_strength")


## The fill's edge (as shown now, or where the value will put it) and start in this bar's own px, for effects placed
## on it.
func edge_x(at_value: bool = false) -> float:
	var span: Vector2 = UiArt.fill_span(piece)
	return size.x * lerpf(span.x, span.y, _target if at_value else _shown)


func fill_start_x() -> float:
	return size.x * UiArt.fill_span(piece).x


func _change(v: float) -> void:
	var change: float = v - _target
	var was: float = _target
	_target = v
	if _shader == null:
		return
	var hit_min: float = UiTokens.num("o2_life.hit_min")
	if change < 0.0:
		_ghost = maxf(_ghost, _shown)
		_shown = minf(_shown, v)
		if -change >= hit_min:
			_hold = UiTokens.num("o2_life.ghost_delay_s")
			dropped.emit(-change)
	elif change >= UiTokens.num("o2_life.gain_min"):
		gained.emit(change)
	var full: float = UiTokens.num("o2_life.mega.full_at")
	if was < full and v >= full:
		filled.emit()


func _process(delta: float) -> void:
	_clock += delta
	_shown += (value - _shown) * (1.0 - exp(-delta / UiTokens.num("o2_life.rise_ease_s")))
	if _hold > 0.0:
		_hold -= delta
	else:
		_ghost -= UiTokens.num("o2_life.ghost_rate") * delta
	_ghost = maxf(_ghost, _shown)
	_flash = move_toward(_flash, 0.0, delta * UiTokens.num("o2_life.flash_amount") / UiTokens.num("o2_life.flash_s"))
	_glow = move_toward(_glow, 0.0, delta * UiTokens.num("o2_life.glow_strength") / UiTokens.num("o2_life.glow_s"))
	_slosh += (slosh_target - _slosh) * (1.0 - exp(-delta / UiTokens.num("o2_life.slosh_ease_s")))
	_show()


func _show() -> void:
	var low: Dictionary = {"hz": UiTokens.num("o2_life.low.pulse_hz"), "amp": UiTokens.num("o2_life.low.pulse_amp")}
	var warn: float = float(low["amp"]) * (0.5 - 0.5 * cos(TAU * _clock * float(low["hz"]))) if _alarm else 0.0
	var wave: float = 0.5 + 0.5 * sin(TAU * _clock * UiTokens.num("o2_life.mega.glow_hz"))
	var steady: float = glow_base * (0.55 + 0.45 * wave) * smoothstep(0.0, 0.1, value)
	_shader.set_shader_parameter(&"amount", _shown)
	_shader.set_shader_parameter(&"ghost", _ghost)
	_shader.set_shader_parameter(&"warn", warn)
	_shader.set_shader_parameter(&"flash", _flash)
	_shader.set_shader_parameter(&"glow", maxf(_glow, steady))
	_shader.set_shader_parameter(&"lift", steady)
	_shader.set_shader_parameter(&"slosh", _slosh)
	_shader.set_shader_parameter(&"clock", _clock)
