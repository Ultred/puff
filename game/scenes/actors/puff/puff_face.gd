class_name PuffFace
extends Node2D
## One size drawing's face, from the overlays cut out of the approved sheets (art/faces, assets/cast/puff_faces/
## faces.json). With the body's own face nothing is drawn; any other look (a blink, a mood) covers it with the body's
## underpaint, then a mouth, then eyes. A child of the drawing, in its texture pixels, so the face sits, scales,
## turns and fades with the body at every size. A look the body has no piece for keeps that half as drawn.

const PATH := "res://assets/cast/puff_faces/faces.json"

static var _table: Dictionary = {}

var _entry: Dictionary
var _pivot: Vector2
var _shown: String = ""
var _under := Sprite2D.new()
var _mouth := Sprite2D.new()
var _eyes := Sprite2D.new()


## The faces.json entry for a body, or {} when there is none.
static func entry_for(body: String) -> Dictionary:
	if _table.is_empty() and FileAccess.file_exists(PATH):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_table = data if data is Dictionary else {}
	var entry: Variant = _table.get(body, {})
	return entry if entry is Dictionary and (entry as Dictionary).has("eyes") else {}


func setup(entry: Dictionary) -> void:
	_entry = entry
	_pivot = _vec(entry["pivot"])
	for sprite: Sprite2D in [_under, _mouth, _eyes]:
		sprite.centered = false
		add_child(sprite)
	_place(_under, entry["underpaint"])
	visible = false


func show_look(look: FaceLook) -> void:
	var own: String = _entry["default"]
	var eyes: String = String(_entry["blink"][look.lids]) if look.lids > 0 else _pick(look.eyes, "eyes", own)
	var mouth: String = _pick(look.mouth, "mouth", own)
	var key: String = eyes + "/" + mouth
	if key == _shown:
		return
	_shown = key
	visible = eyes != own or mouth != own
	if visible:
		_place(_eyes, _entry["eyes"][eyes])
		_place(_mouth, _entry["mouth"][mouth])


# The first wanted piece this body has, else its own.
func _pick(names: Array, kind: String, own: String) -> String:
	for name: Variant in names:
		if (_entry[kind] as Dictionary).has(name):
			return name
	return own


func _place(sprite: Sprite2D, piece: Dictionary) -> void:
	sprite.texture = load(String(piece["texture"]))
	sprite.position = _vec(piece["offset"]) - _pivot
	sprite.scale = Vector2.ONE * float(piece.get("scale", 1.0))


static func _vec(values: Array) -> Vector2:
	return Vector2(float(values[0]), float(values[1]))
