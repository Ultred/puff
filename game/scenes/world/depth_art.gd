class_name DepthArt
extends RefCounted
## Looks up the cut art the depth layers use: "kind/name" from assets/assets.json (hazards, pickups, vfx), a bare
## name from the depth layers' own manifest (data/depth.json "manifest").

const ASSETS := "res://assets/assets.json"

var _cut: Dictionary
var _own: Dictionary
var _textures: Dictionary = {}


func _init(own_manifest: String) -> void:
	_cut = JSON.parse_string(FileAccess.get_file_as_string(ASSETS))
	_own = JSON.parse_string(FileAccess.get_file_as_string(own_manifest))


func texture(name: String) -> Texture2D:
	if not _textures.has(name):
		_textures[name] = load(String(_entry(name)["texture"]))
	return _textures[name]


## The texture's pivot (alpha-weighted visual centre) in texture pixels.
func pivot(name: String) -> Vector2:
	var p: Array = _entry(name)["pivot"]
	return Vector2(float(p[0]), float(p[1]))


## A sprite of the named art, scaled so it is width_px across on the 960 x 540 field, with the pivot at its origin.
func sprite(name: String, width_px: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture(name)
	s.centered = false
	s.offset = -pivot(name)
	s.scale = Vector2.ONE * width_px / float(s.texture.get_width())
	return s


func _entry(name: String) -> Dictionary:
	if name.contains("/"):
		var parts: PackedStringArray = name.split("/")
		return _cut[parts[0]][parts[1]]
	return _own[name]
