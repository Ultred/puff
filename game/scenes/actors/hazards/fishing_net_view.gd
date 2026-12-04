class_name FishingNetView
extends HazardView
## The fishing net built from its cut pieces over its band (top .. bottom): the rope with floats on top, whole copies of
## the mesh tile down the middle (squeezed a little to fit), the weighted edge at the foot, each scaled to the tile's
## mesh pitch. When Puff meets it, the mesh bows away from him around his height on a spring and wobbles back (data
## "bow"); the floats bob. Gone once smashed; no shadow (data contact_shadow).

var net: FishingNet:
	get:
		return item as FishingNet

var _pieces: Dictionary
var _logic: float
var _left: float
var _mesh: TileColumn
var _top: Sprite2D
var _bottom: Sprite2D
var _spring: Spring
var _touched: bool = false


func _build() -> void:
	_pieces = FrameAnim.anim(Tuning.data.text(_path + "pieces"))
	var tile: Dictionary = _pieces["tile"]
	_logic = look("width_px") / float(tile["size"][0])
	# The pieces line up on the mesh's left side.
	_left = -look("width_px") * 0.5 + float(tile["left_x"]) * _logic
	_mesh = add_column(tile, _logic, float(tile["left_x"]))
	_mesh.position.x = _left
	_mesh.allow_bow(look("bow.push_px") * 2.0)
	_top = _hung("top", 1.0)
	_bottom = _hung("bottom", 0.0)
	_spring = Spring.new(Tuning.data.table(_path + "bow"), 0.0)


## A piece at its pitch scale, hung on its left side at `v` of its height (0 its top, 1 its bottom).
func _hung(key: String, v: float) -> Sprite2D:
	var entry: Dictionary = _pieces[key]
	var sprite: Sprite2D = add_piece(entry, _logic * float(entry["scale"]),
			Vector2(float(entry["left_x"]), float(entry["size"][1]) * v))
	sprite.position.x = _left
	return sprite


## How far the mesh is bowed now, in logic px (0 at rest).
func bowed() -> float:
	return _spring.value * look("bow.push_px")


func _animate(dt: float) -> void:
	for node: Node2D in [_mesh, _top, _bottom]:
		node.visible = not net.smashed
	if net.touched and not _touched:
		_touched = true
		_spring.kick(look("bow.kick"))
	_spring.step(dt)
	var top_y: float = net.top - hazard.y
	var bottom_y: float = net.bottom - hazard.y
	var overlap: float = look("overlap_px")
	var bob: float = sin(clock * TAU * look("float_bob_hz")) * look("float_bob_px")
	_top.position.y = top_y + _height(_top) + bob
	_bottom.position.y = bottom_y - _height(_bottom)
	var mesh_top: float = top_y + _height(_top) - overlap
	_mesh.show_band(mesh_top, _bottom.position.y + overlap, mesh_top, true)
	_mesh.bow(net.touch_y - hazard.y, look("bow.reach_px"), bowed())


func _height(sprite: Sprite2D) -> float:
	return sprite.texture.get_height() * sprite.scale.y
