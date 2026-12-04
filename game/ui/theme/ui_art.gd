class_name UiArt
extends RefCounted
## The UI art pieces (rasterized at the art scale by tools/raster_ui.gd) as textures that report their size in logic px.
## Drawing a 3x texture at 1/3 keeps it sharp on 1440p phones; mipmaps keep it clean on small ones.

static var _textures: Dictionary = {}


static func texture(piece: StringName) -> Texture2D:
	if not _textures.has(piece):
		var source: Texture2D = load(UiTokens.text("art.dir") + piece + ".png")
		var image: Image = source.get_image()
		if not image.has_mipmaps():
			image.generate_mipmaps()
		var made := ImageTexture.create_from_image(image)
		made.set_size_override(Vector2i((Vector2(image.get_size()) / UiTokens.num("art.scale")).round()))
		_textures[piece] = made
	return _textures[piece]


## The 9-slice margins of a piece in logic px (left, top, right, bottom).
static func nine(piece: StringName) -> Vector4:
	return UiTokens.margins("art.nine." + piece)


static func stylebox(piece: StringName) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = texture(piece)
	var m: Vector4 = nine(piece)
	box.texture_margin_left = m.x
	box.texture_margin_top = m.y
	box.texture_margin_right = m.z
	box.texture_margin_bottom = m.w
	return box


static func patch(piece: StringName) -> NinePatchRect:
	var rect := NinePatchRect.new()
	rect.texture = texture(piece)
	var m: Vector4 = nine(piece)
	rect.patch_margin_left = int(m.x)
	rect.patch_margin_top = int(m.y)
	rect.patch_margin_right = int(m.z)
	rect.patch_margin_bottom = int(m.w)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


static func icon(piece: StringName, side: float) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture(piece)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.custom_minimum_size = Vector2(side, side)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect
