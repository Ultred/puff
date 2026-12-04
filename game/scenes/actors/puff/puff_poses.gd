class_name PuffPoses
extends RefCounted
## Puff's whole-body poses, cut from the approved sheets: assets/cast/poses.json, one node per pose: a Bend when the
## pose has a weight map (data/bend.json "poses"), all on the rig's one BendDrive, else a plain Sprite2D.
## Each pose is scaled so its ball matches the shown radius, so growth is continuous whichever pose shows.
## An entry: {texture, pivot [x, y] (the ball centre, source px), radius (the ball's, source px), facing, angle
## (the drawing's heading, degrees clockwise)}. Each sprite is turned back by its angle, so all poses share one heading.
## Until the file exists, every pose is a placeholder disc so the rig still runs.

const PATH := "res://assets/cast/poses.json"
const CHARACTER := "puff"
const RADIUS_KEYS: Array[String] = ["radius", "ball_radius", "ball_r"]
const PIVOT_KEYS: Array[String] = ["pivot", "ball_centre", "ball_center"]
const PLACEHOLDER_PX := 128

## Pose names in the order their nodes were made (index matches sprites).
var names: Array[String] = []
## One node per pose, a Bend or a Sprite2D; either way its origin is the ball centre.
var sprites: Array[Node2D] = []
var is_placeholder: bool = false

var _radius: PackedFloat32Array
var _mirror: PackedFloat32Array
var _angle: PackedFloat32Array


## `wanted` lists every pose the rig may ask for; poses.json may hold fewer, and a missing one is skipped. Given
## `data` and `drive`, a pose with a weight map is built as a Bend on that drive.
func build(
	parent: Node2D, wanted: Array[String], fill: Color, line: Color, data: TuningData = null, drive: BendDrive = null
) -> void:
	var table: Dictionary = _read()
	is_placeholder = table.is_empty()
	var disc: Texture2D = _disc(fill, line) if is_placeholder else null
	for name: String in wanted:
		var entry: Dictionary = table.get(name, BendWeights.pose_entry(CHARACTER, name))
		if not is_placeholder and entry.is_empty():
			continue
		var bend: Bend = null
		if not is_placeholder and data != null and drive != null:
			bend = Bend.for_pose(data, CHARACTER, name, drive)
		var sprite: Node2D = bend if bend != null else _sprite(disc, entry)
		sprite.name = name.to_pascal_case()
		parent.add_child(sprite)
		if is_placeholder:
			_radius.append(PLACEHOLDER_PX * 0.5 - 2.0)
			_mirror.append(1.0)
			_angle.append(0.0)
		else:
			_radius.append(float(_first(entry, RADIUS_KEYS)))
			_mirror.append(-1.0 if String(entry.get("facing", "right")) == "left" else 1.0)
			_angle.append(deg_to_rad(float(entry.get("angle", 0.0))))
		# A mirrored drawing turns the other way, so its correction does too.
		sprite.rotation = -_angle[-1] * _mirror[-1]
		names.append(name)
		sprites.append(sprite)


func has(name: String) -> bool:
	return names.has(name)


func index(name: String) -> int:
	return names.find(name)


## The ball's radius in the pose's texture px.
func radius(i: int) -> float:
	return _radius[i]


## Where the pose's nose points in its own texture (unit vector), for checks that the heading stays continuous.
func forward(i: int) -> Vector2:
	return Vector2(_mirror[i], 0.0).rotated(_angle[i])


## Scales every pose so its ball shows at radius r (logic px).
func fit(r: float) -> void:
	for i: int in sprites.size():
		var s: float = r / _radius[i]
		sprites[i].scale = Vector2(s * _mirror[i], s)


## The pose's Bend, or null when it is a plain sprite or missing.
func bend_of(name: String) -> Bend:
	var i: int = index(name)
	return sprites[i] as Bend if i >= 0 else null


# A plain sprite with its offset on the pivot (a Bend's origin is the pivot already); the disc until the cut lands.
func _sprite(disc: Texture2D, entry: Dictionary) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.centered = false
	if disc != null:
		sprite.texture = disc
		sprite.offset = -Vector2.ONE * PLACEHOLDER_PX * 0.5
	else:
		sprite.texture = load(_texture_path(String(entry["texture"])))
		sprite.offset = -_vec(_first(entry, PIVOT_KEYS))
	return sprite


func _read() -> Dictionary:
	if not FileAccess.file_exists(PATH):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not data is Dictionary:
		push_warning("poses.json is not an object")
		return {}
	var table: Variant = (data as Dictionary).get(CHARACTER, (data as Dictionary).get("poses", data))
	if table is Dictionary and (table as Dictionary).has(CHARACTER):
		table = table[CHARACTER]
	if table is Array:
		var by_name: Dictionary = {}
		for entry: Dictionary in table:
			by_name[String(entry.get("name", entry.get("pose", "")))] = entry
		table = by_name
	return table if table is Dictionary else {}


func _texture_path(path: String) -> String:
	return path if path.begins_with("res://") else PATH.get_base_dir().path_join(path)


# A plain disc for every pose until the real poses land; nothing from the old vector parts.
func _disc(fill: Color, line: Color) -> Texture2D:
	var image := Image.create_empty(PLACEHOLDER_PX, PLACEHOLDER_PX, true, Image.FORMAT_RGBA8)
	var centre := Vector2.ONE * PLACEHOLDER_PX * 0.5
	for y: int in PLACEHOLDER_PX:
		for x: int in PLACEHOLDER_PX:
			var d: float = Vector2(x + 0.5, y + 0.5).distance_to(centre)
			var edge: float = PLACEHOLDER_PX * 0.5 - 2.0
			var colour: Color = fill if d < edge - 5.0 else line
			colour.a = clampf(edge - d + 0.5, 0.0, 1.0)
			image.set_pixel(x, y, colour)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


static func _first(entry: Dictionary, keys: Array[String]) -> Variant:
	for key: String in keys:
		if entry.has(key):
			return entry[key]
	assert(false, "a pose entry is missing one of %s" % [keys])
	return null


static func _vec(values: Array) -> Vector2:
	return Vector2(float(values[0]), float(values[1]))
