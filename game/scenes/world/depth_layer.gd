class_name DepthLayer
extends Parallax2D
## One depth layer from a data/depth.json "layers" entry, driven by the run's distance instead of a camera:
## scroll_offset.x = -distance x scroll, repeating every period. Painted pieces share one haze material
## (scenes/world/haze.gdshader); the light stand-ins add on top. Vertical drift follows Puff's height. The "floor"
## layer is the sand (SeabedStrips), which follows the run's Seabed itself, so it never scrolls as a whole.

const HAZE := preload("res://scenes/world/haze.gdshader")
## Haze shader parameters a layer may set, with the value that leaves the painting as it is.
const HAZE_KEYS: Dictionary[String, float] = {
	"haze": 0.0, "flatten": 0.0, "red_loss": 0.0, "darken": 0.0, "lod": 0.0, "saturation": 1.0, "contrast": 1.0,
	"contrast_mid": 0.45, "value": 1.0,
}

## The widest view a repeating layer must fill (a 20:9 phone at the back layers' zoom), unless its spec says.
const COVER_PX := 1400.0

var spec: Dictionary
## The toggle this layer belongs to ("" = always shown).
var effect: String
var period: float
var haze_material: ShaderMaterial

var _animate: Callable
var _floor: SeabedStrips
var _life: SeabedLife
var _seabed: Seabed


func setup(layer_spec: Dictionary, haze: Dictionary) -> void:
	spec = layer_spec
	name = String(spec["id"])
	effect = String(spec["effect"])
	ignore_camera_scroll = true
	match String(spec["kind"]):
		"image", "strip":
			period = DepthPieces.wide(self, spec)
		"props":
			period = DepthPieces.props(self, spec)
		"particles":
			period = DepthFx.particles(self, spec)
		"shafts":
			period = DepthFx.shafts(self, spec)
			_animate = Callable(DepthFx, &"sway")
		"caustics":
			period = DepthFx.caustics(self, spec)
			_animate = Callable(DepthFx, &"pulse")
		"floor":
			_floor = SeabedStrips.new()
			_floor.use_parent_material = true
			add_child(_floor)
		"sand_life":
			_life = SeabedLife.new()
			_life.use_parent_material = true
			add_child(_life)
			_life.setup(spec)
	if _floor == null and _life == null:
		repeat_size = Vector2(period, 0.0)
		repeat_times = ceili(float(spec.get("cover_px", COVER_PX)) / period) + 1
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
			haze_material.set_shader_parameter(StringName(key), float(spec.get(key, HAZE_KEYS[key])))
		if spec.has("cool"):
			haze_material.set_shader_parameter(&"cool", DepthFx.rgb(spec["cool"]))
		material = haze_material
	if _floor != null:
		_floor.setup(spec, haze_material)


func set_floor(seabed: Seabed) -> void:
	_seabed = seabed


## flat = every layer at the play speed (the parallax toggle off); rise = how far Puff sits below the drift line.
func show_at(distance: float, flat: bool, rise: float, t: float) -> void:
	if _floor != null:
		_floor.show_floor(_seabed, distance)
		return
	if _life != null:
		_life.show_life(_seabed, distance, t)
		return
	var speed: float = 1.0 if flat else float(spec["scroll"])
	scroll_offset = Vector2(-distance * speed, -float(spec["drift"]) * rise)
	if _animate.is_valid():
		_animate.call(self, spec, t)
	if spec.has("sway"):
		for child: Node in get_children():
			DepthFx.sway_prop(child as Sprite2D, t)


## Trails the painting along x by the layer's "speed_feel" smear_px at feel 1 (nothing for layers without one).
func set_smear(feel: float) -> void:
	if haze_material != null and spec.has("speed_feel"):
		haze_material.set_shader_parameter(&"smear", float(spec["speed_feel"].get("smear_px", 0.0)) * feel)


func set_haze(on: bool) -> void:
	var all: Array[ShaderMaterial] = []
	if haze_material != null:
		all.append(haze_material)
	if _floor != null:
		all.append(_floor.fill_material())
	for m: ShaderMaterial in all:
		m.set_shader_parameter(&"strength", 1.0 if on else 0.0)


## Fades each piece by weight_at(x) (0..1) at the screen x of its copy nearest the view, hiding those at 0; uses
## self_modulate so it stacks with fade_over.
## Sand life takes the callable and applies it as it builds. Sand life takes the callable and applies it as it builds.
func fade_by(weight_at: Callable) -> void:
	if _life != null:
		_life.weight_at = weight_at
		return
	var span: float = period * get_global_transform().get_scale().x
	for child: Node in get_children():
		var s := child as Sprite2D
		if s == null:
			continue
		var x: float = fposmod(DepthPieces.screen_rect(s).get_center().x + span * 0.25, span) - span * 0.25
		var weight: float = weight_at.call(x)
		s.self_modulate.a = weight
		s.visible = weight > 0.0


## Fades every piece whose on-screen copy overlaps any of targets toward alpha, and back to full when none does.
func fade_over(targets: Array[Rect2], alpha: float, step: float) -> void:
	var span: float = period * get_global_transform().get_scale().x
	for child: Node in get_children():
		var s := child as Sprite2D
		if s == null:
			continue
		var rect: Rect2 = DepthPieces.screen_rect(s)
		var wanted: float = 1.0
		for target: Rect2 in targets:
			var copy: Rect2 = rect
			copy.position.x += roundf((target.get_center().x - rect.get_center().x) / span) * span
			if copy.intersects(target):
				wanted = alpha
		s.modulate.a = move_toward(s.modulate.a, wanted, step)
