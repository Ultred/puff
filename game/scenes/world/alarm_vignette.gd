class_name AlarmVignette
extends ColorRect
## Low air at the screen's edges: a deep navy band (theme "low_air") along all four edges, the top included (the HUD
## is drawn over it), the same width in pixels on every side at any aspect ratio, fading in slowly while O2 is low and
## breathing, like the light fading; never red, never flashing. Strength and pulse: data/depth.json "alarm_vignette"
## (its inner/outer are no longer used); the band's width: theme o2_life.low.edge_band.

const EDGE := preload("res://scenes/world/alarm_edge.gdshader")

var _cfg: Dictionary
var _material := ShaderMaterial.new()
var _on: bool = false
var _level: float = 0.0
var _clock: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cfg = Tuning.data.table("depth")["alarm_vignette"]
	_material.shader = EDGE
	_material.set_shader_parameter(&"band", UiTokens.num("o2_life.low.edge_band"))
	var dusk: Color = UiTokens.color(&"low_air")
	_material.set_shader_parameter(&"tint", Vector3(dusk.r, dusk.g, dusk.b))
	material = _material
	_show()


func set_active(on: bool) -> void:
	_on = on


## How strongly it shows now, 0..1 of the pulse's top (tests read it).
func level() -> float:
	return _level


func _process(delta: float) -> void:
	var fade: float = float(_cfg["fade_in_s"] if _on else _cfg["fade_out_s"])
	_level = move_toward(_level, 1.0 if _on else 0.0, delta / fade)
	_clock = _clock + delta if _level > 0.0 else 0.0
	_show()


func _show() -> void:
	_material.set_shader_parameter(&"aspect", size.x / maxf(size.y, 1.0))
	var span: Array = _cfg["strength"]
	var wave: float = 0.5 - 0.5 * cos(_clock * TAU * float(_cfg["pulse_hz"]))
	_material.set_shader_parameter(&"strength", _level * lerpf(float(span[0]), float(span[1]), wave))
	visible = _level > 0.0
