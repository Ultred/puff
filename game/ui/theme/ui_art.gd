class_name UiArt
extends RefCounted
## The UI pieces cut from the approved ChatGPT kit (art/ui_kit/cut_ui.py writes them and assets/ui_kit/ui_kit.json)
## as textures that report their size in logic px. A piece is drawn at 1/scale of its source pixels: the theme's
## art scale by default, or a larger divisor (art.hud_scale, art.small_scale) where it must sit smaller. Mipmaps keep
## it clean when it shrinks; the source resolution keeps it sharp on 1440p phones.

static var _manifest: Dictionary = {}
static var _textures: Dictionary = {}


## The manifest entry of a piece: texture, size and pivot in source px, nine-slice margins, fill span.
static func entry(piece: StringName) -> Dictionary:
	if _manifest.is_empty():
		_manifest = ArtManifest.read(UiTokens.text("art.manifest"))
	assert(_manifest.has(String(piece)), "no UI piece %s in the kit manifest" % piece)
	return _manifest[String(piece)]


static func pieces() -> Array:
	entry(&"panel")
	return _manifest.keys()


## The divisor for a scale: a token (&"scale", &"hud_scale", &"small_scale") or a number of source px per logic px.
static func divisor(scale: Variant) -> float:
	return UiTokens.num("art." + String(scale)) if scale is StringName else float(scale)



static func texture(piece: StringName, scale: Variant = &"scale") -> Texture2D:
	return _load(String(entry(piece)["texture"]), divisor(scale))


static func _load(path: String, div: float) -> Texture2D:
	var key: String = "%s@%s" % [path, div]
	if not _textures.has(key):
		var image: Image = (load(path) as Texture2D).get_image()
		if not image.has_mipmaps():
			image.generate_mipmaps()
		var made := ImageTexture.create_from_image(image)
		made.set_size_override(Vector2i((Vector2(image.get_size()) / div).round()))
		_textures[key] = made
	return _textures[key]


## The 9-slice margins of a piece in logic px at a scale (left, top, right, bottom).
static func nine(piece: StringName, scale: Variant = &"scale") -> Vector4:
	var m: Array = entry(piece).get("nine", [0, 0, 0, 0])
	return Vector4(m[0], m[1], m[2], m[3]) / divisor(scale)


## The pivot (the rope's top for hanging pieces, else the middle) in logic px at a scale.
static func pivot(piece: StringName, scale: Variant = &"scale") -> Vector2:
	var p: Array = entry(piece)["pivot"]
	return Vector2(p[0], p[1]) / divisor(scale)


## Where a meter's fill runs, as UV x from its empty end to its full end.
static func fill_span(piece: StringName) -> Vector2:
	var e: Dictionary = entry(piece)
	var span: Array = e.get("fill", [0, e["size"][0]])
	return Vector2(span[0], span[1]) / float(e["size"][0])


static func stylebox(piece: StringName, scale: Variant = &"scale") -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = texture(piece, scale)
	var m: Vector4 = nine(piece, scale)
	box.texture_margin_left = m.x
	box.texture_margin_top = m.y
	box.texture_margin_right = m.z
	box.texture_margin_bottom = m.w
	return box


static func patch(piece: StringName, scale: Variant = &"scale") -> NinePatchRect:
	var rect := NinePatchRect.new()
	rect.texture = texture(piece, scale)
	var m: Vector4 = nine(piece, scale)
	rect.patch_margin_left = int(m.x)
	rect.patch_margin_top = int(m.y)
	rect.patch_margin_right = int(m.z)
	rect.patch_margin_bottom = int(m.w)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


## A piece fitted inside a square of `side` logic px, keeping its shape.
static func icon(piece: StringName, side: float) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture(piece)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.custom_minimum_size = Vector2(side, side)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


## A square picture `side` logic px wide that turns about its middle and ignores the mouse (a sparkle).
static func glint(art: Texture2D, side: float) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = art
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.size = Vector2.ONE * side
	rect.pivot_offset = rect.size * 0.5
	return rect
