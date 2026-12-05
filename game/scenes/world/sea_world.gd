class_name SeaWorld
extends Node2D
## The painted world around the play layer, from data/depth.json: the depth layers and the sand floor (following the
## run's Seabed) behind it, the contact shadows on the sand and the vignette (so it darkens the world, never Puff,
## the hazards or the HUD), and in a node above the play layer the front layers (occluders, near bubbles). Driven by
## the run's distance, speed and Puff's height, no camera; the distance also picks the biome (data/biomes.json).

const VIGNETTE := preload("res://scenes/world/vignette.gdshader")

## The sand floor's grade (its haze material), for things seated in the sand (the buried pearl's mound) so they share
## its light; null until a world is built.
static var floor_grade: ShaderMaterial

## Effect id -> shown (data/depth.json "effects"); the run hides run_off.
var on: Dictionary = {}
var back := DepthStack.new()
var front := DepthStack.new()
var shadows := ContactShadows.new()
var vignette := ColorRect.new()

var _depth: Dictionary
var _seabed: Seabed


## skip: effect ids whose layers aren't built (the run leaves out the stand-ins it never shows).
func build(depth: Dictionary, front_root: Node, field: Vector2, skip: Array = []) -> void:
	_depth = depth
	for effect: Dictionary in depth["effects"]:
		on[String(effect["id"])] = not skip.has(effect["id"])
	var biomes := Biomes.new(Tuning.data)
	back.build(depth["layers"], depth, skip, biomes)
	for layer: DepthLayer in back.layers:
		if layer.spec["kind"] == "floor":
			floor_grade = layer.haze_material
	add_child(back)
	shadows.setup(depth["shadow"])
	add_child(shadows)
	front.build(depth["front"], depth, skip, biomes)
	front_root.add_child(front)
	var cfg: Dictionary = depth["vignette"]
	var mat := ShaderMaterial.new()
	mat.shader = VIGNETTE
	mat.set_shader_parameter(&"strength", float(cfg["strength"]))
	mat.set_shader_parameter(&"inner", float(cfg["inner"]))
	mat.set_shader_parameter(&"outer", float(cfg["outer"]))
	mat.set_shader_parameter(&"hud_share", float(cfg["hud_px"]) / field.y)
	vignette.material = mat
	vignette.size = field
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vignette)


func set_floor(seabed: Seabed) -> void:
	_seabed = seabed
	back.set_floor(seabed)


## The visible field (a wide phone shows more than the design width).
func fit(visible_size: Vector2) -> void:
	vignette.size = visible_size


## speed_share: 0 at run speed, 1 at full boost; casters as for ContactShadows; fade_targets are the screen boxes
## (Puff, warnings) the occluders fade over; feel is the speed feel 0..1.
func show_at(distance: float, speed_share: float, puff_y: float, casters: Array[Vector3],
		fade_targets: Array[Rect2], t: float, dt: float, feel: float = 0.0) -> void:
	back.show_at(distance, speed_share, puff_y, t, on, feel)
	front.show_at(distance, speed_share, puff_y, t, on, feel)
	var fade: Dictionary = _depth["occluder_fade"]
	var grown: Array[Rect2] = []
	for target: Rect2 in fade_targets:
		grown.append(target.grow(float(fade["pad_px"])))
	front.fade_over(grown, fade, dt)
	shadows.visible = on["shadows"]
	shadows.show_under(casters, func(x: float) -> float: return _seabed.at(distance + x))
	vignette.visible = on["vignette"]
