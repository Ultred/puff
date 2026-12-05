class_name ShieldDepth
extends RefCounted
## Puff inside the Bubble Shield as a sphere: every drawing of the bubble (ring, in-betweens, teardrop, hit
## and break, rim bubbles) is drawn twice from the same art, a soft mask splitting it across the bubble's middle: the
## half toward "front_deg" (where the highlights are painted) over Puff, the other half under him and fainter, so a rim
## bubble passes behind him on the back arc and in front on the front arc. The same shader draws the speed look on the
## rim (rush). Numbers: data/puff_rig.json "shield.depth" and "shield.rush".

const SHADER := preload("res://scenes/actors/puff/shield_depth.gdshader")

var _cfg: Dictionary
var _front_root: Node2D
var _fronts: Array[Sprite2D] = []
var _backs: Array[Sprite2D] = []
## Each holder of front drawings and its twin behind Puff.
var _holders: Dictionary[Node2D, Node2D] = {}


## `front_root` holds the drawings over Puff; `back_root` (drawn before him) gets their twins.
func _init(cfg: Dictionary, front_root: Node2D, back_root: Node2D) -> void:
	_cfg = cfg
	_front_root = front_root
	_holders[front_root] = back_root


## From now on each of `fronts` (under the front root) shows only its front half, and a twin its back half behind Puff.
func split(fronts: Array[ArtSprite]) -> void:
	for front: ArtSprite in fronts:
		_split(front)


func _split(front: Sprite2D) -> void:
	front.material = _material(0.0)
	var twin := Sprite2D.new()
	twin.centered = false
	twin.texture_filter = front.texture_filter
	twin.material = _material(1.0)
	twin.visible = false
	_twin_of(front.get_parent() as Node2D).add_child(twin)
	_fronts.append(front)
	_backs.append(twin)


## The twin drawn behind Puff for `front`, or null.
func back_of(front: Sprite2D) -> Sprite2D:
	var i: int = _fronts.find(front)
	return _backs[i] if i >= 0 else null


## The speed look's fixed numbers (data "shield.rush": lead, trail, glint) on every drawing's shader.
func setup_rush(cfg: Dictionary) -> void:
	var lead: Dictionary = cfg["lead"]
	var trail: Dictionary = cfg["trail"]
	var glint: Dictionary = cfg["glint"]
	var values: Dictionary = {&"lead_bright": lead["bright"], &"lead_sat": lead["sat"], &"lead_lift": lead["lift"],
		&"lead_crisp": lead["crisp"], &"lead_cos": ShieldSpeedLook.vec(lead["cos"]), &"rim_from": lead["rim_from"],
		&"trail_fade": trail["fade"], &"trail_soft_px": trail["soft_px"], &"trail_cos": ShieldSpeedLook.vec(trail["cos"]),
		&"glint_bright": glint["bright"], &"glint_width": glint["width"], &"glint_reach": glint["reach"]}
	for key: StringName in values:
		_set_all(key, values[key])


## How much the speed look shows now (0..1) and where its glint is on its slide (0..1).
func rush(amount: float, glint: float) -> void:
	_set_all(&"rush", amount)
	_set_all(&"glint", glint)


func _set_all(key: StringName, value: Variant) -> void:
	for sprites: Array[Sprite2D] in [_fronts, _backs]:
		for sprite: Sprite2D in sprites:
			(sprite.material as ShaderMaterial).set_shader_parameter(key, value)


## Copies every drawing to its twin and splits both at the bubble's middle `centre` (front root's space), `radius` its
## size.
func sync(centre: Vector2, radius: float) -> void:
	for holder: Node2D in _holders:
		if holder != _front_root:
			_holders[holder].transform = holder.transform
	var front_way: Vector2 = Vector2.from_angle(deg_to_rad(float(_cfg["front_deg"])))
	for i: int in _fronts.size():
		var front: Sprite2D = _fronts[i]
		var twin: Sprite2D = _backs[i]
		twin.visible = front.visible
		if not front.visible or radius <= 0.0:
			continue
		twin.texture = front.texture
		twin.offset = front.offset
		twin.transform = front.transform
		twin.modulate = front.modulate
		# The drawing's own px to the signed distance toward the front: d = (A p + t - centre) . n / radius.
		var place: Transform2D = _to_root(front)
		var axis := Vector2(place.x.dot(front_way), place.y.dot(front_way)) / radius
		var bias: float = (place.origin - centre).dot(front_way) / radius
		var ahead := Vector2(place.x.x, place.y.x) / radius
		var ahead_bias: float = (place.origin.x - centre.x) / radius
		for sprite: Sprite2D in [front, twin]:
			var mat: ShaderMaterial = sprite.material
			mat.set_shader_parameter(&"axis", axis)
			mat.set_shader_parameter(&"bias", bias)
			mat.set_shader_parameter(&"fwd_axis", ahead)
			mat.set_shader_parameter(&"fwd_bias", ahead_bias)


func _material(back: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter(&"back", back)
	mat.set_shader_parameter(&"soft", float(_cfg["soft"]))
	mat.set_shader_parameter(&"back_alpha", float(_cfg["back_alpha"]))
	return mat


func _twin_of(holder: Node2D) -> Node2D:
	if not _holders.has(holder):
		var twin := Node2D.new()
		_twin_of(holder.get_parent() as Node2D).add_child(twin)
		_holders[holder] = twin
	return _holders[holder]


func _to_root(sprite: Node2D) -> Transform2D:
	var out: Transform2D = sprite.transform
	var node: Node = sprite.get_parent()
	while node != _front_root and node is Node2D:
		out = (node as Node2D).transform * out
		node = node.get_parent()
	return out
