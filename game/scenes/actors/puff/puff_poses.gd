class_name PuffPoses
extends RefCounted
## Puff's whole-body poses, cut from the approved sheets: assets/cast/poses.json, one node per pose: a Bend when the
## pose has a weight map (data/bend.json "poses"), all on the rig's one BendDrive, else a plain Sprite2D.
## Each pose is scaled so its ball matches the shown radius, so growth is continuous whichever pose shows.
## An entry: {texture, pivot [x, y] (the ball centre, source px), radius (the ball's, source px), facing, angle
## (the drawing's heading, degrees clockwise)}. Each sprite is turned back by its angle, so all poses share one heading.

const CHARACTER := "puff"

## Pose names in the order their nodes were made (index matches sprites).
var names: Array[String] = []
## One node per pose, a Bend or a Sprite2D; either way its origin is the ball centre.
var sprites: Array[Node2D] = []

var _radius: PackedFloat32Array
var _texture: PackedStringArray
var _mirror: PackedFloat32Array
var _angle: PackedFloat32Array


## `wanted` lists every pose the rig may ask for; a pose the cut lacks is skipped. A pose with a weight map is built
## as a Bend on `drive`, any other as a plain sprite.
func build(parent: Node2D, wanted: Array[String], data: TuningData, drive: BendDrive) -> void:
	for name: String in wanted:
		var entry: Dictionary = BendWeights.pose_entry(CHARACTER, name)
		if entry.is_empty():
			continue
		var bend: Bend = Bend.for_pose(data, CHARACTER, name, drive)
		var sprite: Node2D = bend if bend != null else _sprite(entry)
		sprite.name = name.to_pascal_case()
		parent.add_child(sprite)
		_radius.append(float(entry["radius"]))
		_texture.append(String(entry["texture"]))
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


## The pose's texture path (its measured reach is keyed by it).
func texture(i: int) -> String:
	return _texture[i]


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


# A plain sprite with its offset on the pivot (a Bend's origin is the pivot already).
func _sprite(entry: Dictionary) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.centered = false
	sprite.texture = load(String(entry["texture"]))
	sprite.offset = -Vector2(float(entry["pivot"][0]), float(entry["pivot"][1]))
	return sprite
