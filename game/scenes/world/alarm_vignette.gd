class_name AlarmVignette
extends ColorRect
## The low-O2 urgency at the screen's edges: the world's vignette shader in the warn colour, fading in while O2 is
## low and pulsing slowly, never over the HUD strip. Numbers: data/depth.json "alarm_vignette"; colour: theme "warn".

const VIGNETTE := preload("res://scenes/world/vignette.gdshader")

var _cfg: Dictionary
var _material := ShaderMaterial.new()
var _on: bool = false
var _level: float = 0.0
var _clock: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var depth: Dictionary = Tuning.data.table("depth")
	_cfg = depth["alarm_vignette"]
	_material.shader = VIGNETTE
	_material.set_shader_parameter(&"inner", float(_cfg["inner"]))
	_material.set_shader_parameter(&"outer", float(_cfg["outer"]))
	_material.set_shader_parameter(&"hud_share", float(depth["vignette"]["hud_px"]) / Tuning.data.num("field.height"))
	var warn: Color = UiTokens.color(&"warn")
	_material.set_shader_parameter(&"tint", Vector3(warn.r, warn.g, warn.b))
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
	var span: Array = _cfg["strength"]
	var wave: float = 0.5 - 0.5 * cos(_clock * TAU * float(_cfg["pulse_hz"]))
	_material.set_shader_parameter(&"strength", _level * lerpf(float(span[0]), float(span[1]), wave))
	visible = _level > 0.0
