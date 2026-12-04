class_name ArtSprite
extends Sprite2D
## A piece cut from the approved sheets, drawn at a logic size from data. The one loader for cut art: the
## manifests are assets/assets.json (art/approved/cut_assets.py: hazards, pickups, vfx, skins) and
## assets/world/world.json (art/world/cut_world.py: the world layers), each {group: {id: entry}}.
## A look is {art: "<group>.<id>", size_px: [w, h] (0 keeps the piece's shape), flip (mirror it to
## face the other way), pivot_at: [u, v] (a share of the piece, where the manifest's pivot isn't the right hinge)}.
## Linear filtering with mipmaps keeps the 3x source clean as it shrinks; motion only ever multiplies `base`.

const MANIFESTS: Array[String] = ["res://assets/assets.json", "res://assets/world/world.json"]

static var _manifest: Dictionary = {}

## The fitted scale, mirrored when flipped; pose() multiplies it.
var base: Vector2 = Vector2.ONE
## The piece's size in logic px at the fitted scale.
var shown: Vector2 = Vector2.ZERO


## The manifest entry of a piece ("hazards.shark"): texture, size and pivot in source px.
static func entry(art: String) -> Dictionary:
	if _manifest.is_empty():
		for path: String in MANIFESTS:
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			assert(parsed is Dictionary, "%s is missing or not an object: run its art/ cutting script" % path)
			_manifest.merge(parsed)
	var parts: PackedStringArray = art.split(".")
	assert(parts.size() == 2 and _manifest.get(parts[0], {}).has(parts[1]), "no piece %s in %s" % [art, MANIFESTS])
	return _manifest[parts[0]][parts[1]]


static func source_size(art: String) -> Vector2:
	return _vec(entry(art)["size"])


static func texture_of(art: String) -> Texture2D:
	return load(String(entry(art)["texture"]))


## A sprite of the look, `size` (logic px) overriding the look's size_px when given.
static func make(look: Dictionary, size: Vector2 = Vector2.ZERO) -> ArtSprite:
	var art: String = String(look["art"])
	var e: Dictionary = entry(art)
	var sprite := ArtSprite.new()
	sprite.texture = texture_of(art)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.centered = false
	var source: Vector2 = _vec(e["size"])
	var pivot: Vector2 = source * _vec(look["pivot_at"]) if look.has("pivot_at") else _vec(e["pivot"])
	sprite.offset = -pivot
	var want: Vector2 = size if size != Vector2.ZERO else _vec(look.get("size_px", [0, 0]))
	assert(want.x > 0.0 or want.y > 0.0, "%s needs a size" % art)
	var fit := Vector2(want.x / source.x, want.y / source.y)
	if want.x <= 0.0:
		fit.x = fit.y
	if want.y <= 0.0:
		fit.y = fit.x
	sprite.shown = source * fit
	sprite.base = fit * Vector2(-1.0 if look.get("flip", false) else 1.0, 1.0)
	sprite.scale = sprite.base
	return sprite


## Stretch (1 = as fitted), turn (radians) and shift (logic px) from the hinge.
func pose(stretch: Vector2 = Vector2.ONE, turn: float = 0.0, shift: Vector2 = Vector2.ZERO) -> void:
	scale = base * stretch
	rotation = turn
	position = shift


static func _vec(values: Array) -> Vector2:
	return Vector2(float(values[0]), float(values[1]))
