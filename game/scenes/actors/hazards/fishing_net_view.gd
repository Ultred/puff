class_name FishingNetView
extends HazardView
## The fishing net hung over its band (top .. bottom): the cut net kept at its own scale, its floats on top and coral
## at the foot, the mesh between them repeated to fill the height; it sways from the top and is gone once smashed.

var net: FishingNet:
	get:
		return item as FishingNet

var _hinge: Node2D


func _build() -> void:
	var body: Dictionary = Tuning.data.table(_path + "body")
	# A net hanging from the surface ends in mesh, not in coral: its variant crops the piece's rows.
	var own: String = _path + "variants.%s" % net.variant
	var cut: Dictionary = Tuning.data.table(own) if Tuning.data.has(own) else {}
	var slice: Array = cut.get("slice_px", body["slice_px"])
	var art: String = String(body["art"])
	var source: Vector2 = ArtSprite.source_size(art)
	var rows: Array = cut.get("rows_px", [0, source.y])
	var per_px: float = source.x / look("width_px")
	var patch := NinePatchRect.new()
	patch.texture = ArtSprite.texture_of(art)
	patch.region_rect = Rect2(0.0, float(rows[0]), source.x, float(rows[1]) - float(rows[0]))
	patch.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	patch.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
	patch.patch_margin_top = int(slice[0])
	patch.patch_margin_bottom = int(slice[1])
	patch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	patch.size = Vector2(source.x, (net.bottom - net.top) * per_px)
	patch.scale = Vector2.ONE / per_px
	patch.position = Vector2(-look("width_px") * 0.5, 0.0)
	_hinge = Node2D.new()
	_hinge.show_behind_parent = true
	_hinge.position = Vector2(0.0, net.top - hazard.y)
	_hinge.add_child(patch)
	add_child(_hinge)


func _animate(_dt: float) -> void:
	_hinge.visible = not net.smashed
	_hinge.rotation = sway()
