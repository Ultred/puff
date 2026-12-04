class_name DepthLayer
extends Parallax2D
## One depth layer from a data/depth.json "layers" entry, driven by the run's distance instead of a camera:
## scroll_offset.x = -distance x scroll, repeating every period. Painted pieces share one haze material
## (scenes/world/haze.gdshader); the light stand-ins add on top. Vertical drift follows Puff's height.

const HAZE := preload("res://scenes/world/haze.gdshader")
const HAZE_KEYS: Array[String] = ["haze", "flatten", "red_loss", "darken", "lod"]

var spec: Dictionary
## The toggle this layer belongs to ("" = always shown).
var effect: String
var period: float
var haze_material: ShaderMaterial

var _animate: Callable


func setup(layer_spec: Dictionary, art: DepthArt, haze: Dictionary) -> void:
	spec = layer_spec
	name = String(spec["id"])
	effect = String(spec["effect"])
	ignore_camera_scroll = true
	match String(spec["kind"]):
		"image", "strip":
			period = DepthPieces.wide(self, spec, art)
		"props":
			period = DepthPieces.props(self, spec, art)
		"particles":
			period = DepthFx.particles(self, spec, art)
		"shafts":
			period = DepthFx.shafts(self, spec)
			_animate = Callable(DepthFx, &"sway")
		"caustics":
			period = DepthFx.caustics(self, spec)
			_animate = Callable(DepthFx, &"pulse")
	repeat_size = Vector2(period, 0.0)
	repeat_times = 2
	if _animate.is_valid():
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = add
	else:
		haze_material = ShaderMaterial.new()
		haze_material.shader = HAZE
		haze_material.set_shader_parameter(&"top_color", DepthFx.rgb(haze["top"]))
		haze_material.set_shader_parameter(&"bottom_color", DepthFx.rgb(haze["bottom"]))
		for key: String in HAZE_KEYS:
			haze_material.set_shader_parameter(StringName(key), float(spec.get(key, 0.0)))
		if spec.has("cool"):
			haze_material.set_shader_parameter(&"cool", DepthFx.rgb(spec["cool"]))
		material = haze_material


## flat = every layer at the play speed (the parallax toggle off); rise = how far Puff sits below the drift line.
func show_at(distance: float, flat: bool, rise: float, t: float) -> void:
	var speed: float = 1.0 if flat else float(spec["scroll"])
	scroll_offset = Vector2(-distance * speed, -float(spec["drift"]) * rise)
	if _animate.is_valid():
		_animate.call(self, spec, t)


func set_haze(on: bool) -> void:
	if haze_material != null:
		haze_material.set_shader_parameter(&"strength", 1.0 if on else 0.0)


## Fades every piece whose on-screen copy overlaps target toward alpha, and back to full when it doesn't.
func fade_over(target: Rect2, alpha: float, step: float) -> void:
	var span: float = period * get_global_transform().get_scale().x
	for child: Node in get_children():
		var s := child as Sprite2D
		if s == null:
			continue
		var rect: Rect2 = DepthPieces.screen_rect(s)
		rect.position.x += roundf((target.get_center().x - rect.get_center().x) / span) * span
		var wanted: float = alpha if rect.intersects(target) else 1.0
		s.modulate.a = move_toward(s.modulate.a, wanted, step)
