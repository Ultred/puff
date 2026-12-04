class_name Bend
extends MeshInstance2D
## One painted pose on a fine grid mesh, bent by bend.gdshader from a BendDrive: a tail that trails the body, fin
## flutter, cheek and belly swell, a body wave and a blink-like eye squeeze, weighted per region by the pose's weight
## map (data/bend.json "poses", built by tools/bend_weights.gd). At rest it draws the pose's exact pixels (same UVs as
## a Sprite2D); it only ever moves them, never redraws. The node's origin is the pose's pivot (the ball centre).
## Several Bends of one character share one drive, so a pose swap carries every spring and phase across.

const SHADER := preload("res://scenes/fx/bend/bend.gdshader")
const FINS := 3
const EYES := 2

var drive: BendDrive
## The ball's radius in texture px (poses.json), so a caller can fit the pose to a shown radius.
var radius: float = 1.0
## The ball centre in texture px (poses.json "pivot"); the node's origin.
var pivot := Vector2.ZERO
## The drawing's heading in radians (poses.json "angle").
var heading: float = 0.0
## Triangles in the mesh (cells with no paint near them are left out).
var triangles: int = 0
## The mesh's rest vertices (pivot at 0) and UVs, and the weight map, for BendMirror.
var rest_points := PackedVector2Array()
var rest_uvs := PackedVector2Array()
var weights: Image
## The uniforms that never change for this pose.
var fixed: Dictionary = {}

var _material := ShaderMaterial.new()
var _slots := PackedInt32Array()


## A Bend for one pose, or null when the pose, its bend entry or its weight map is missing. `shared` is the
## character's drive; without one the Bend makes its own.
static func for_pose(data: TuningData, character: String, pose: String, shared: BendDrive = null) -> Bend:
	var entry: Dictionary = BendWeights.pose_entry(character, pose)
	var rig: Dictionary = data.table("bend")["poses"].get("%s/%s" % [character, pose], {})
	if entry.is_empty() or rig.is_empty() or not ResourceLoader.exists(String(rig["weights"])):
		return null
	var bend := Bend.new()
	bend.setup(load(String(entry["texture"])), entry, rig, data.table("bend"), shared)
	return bend


func setup(pose: Texture2D, entry: Dictionary, rig: Dictionary, cfg: Dictionary, shared: BendDrive = null) -> void:
	pivot = Vector2(float(entry["pivot"][0]), float(entry["pivot"][1]))
	radius = float(entry["radius"])
	heading = deg_to_rad(float(entry.get("angle", 0.0)))
	texture = pose
	mesh = _grid(pose.get_image(), pivot, cfg["grid"])
	_material.shader = SHADER
	material = _material
	drive = shared if shared != null else BendDrive.new(cfg["drive"])
	var roots := PackedVector2Array()
	var fins: Array = rig["fins"]
	for i: int in FINS:
		roots.append(_point(fins[i]["root"], pivot) if i < fins.size() else Vector2.INF)
		_slots.append(drive.slot_index(String(fins[i]["slot"])) if i < fins.size() else -1)
	var eyes: Array = (rig["rigid"] as Array).filter(func(shape: Dictionary) -> bool: return shape.get("eye", false))
	var eye_at := PackedVector2Array()
	var eye_r := PackedFloat32Array()
	for i: int in EYES:
		# A missing eye sits far off the drawing (not at infinity, which the squeeze maths would turn into NaN).
		eye_at.append(_point(eyes[i]["at"], pivot) if i < eyes.size() else Vector2.ONE * 1.0e6)
		eye_r.append(float(eyes[i]["r"]) if i < eyes.size() else 1.0)
	weights = (load(String(rig["weights"])) as Texture2D).get_image()
	fixed = {
		&"tail_root": _point(rig["tail"]["root"], pivot), &"fin_root": roots, &"eye_at": eye_at, &"eye_r": eye_r,
		&"wave_len": float(cfg["drive"]["wave"]["len_r"]) * radius,
		&"wave_head_x": float(rig["wave"]["head_x"]) - pivot.x, &"wave_tail_x": float(rig["wave"]["tail_x"]) - pivot.x,
	}
	_material.set_shader_parameter(&"weights", load(String(rig["weights"])))
	for key: StringName in fixed:
		_material.set_shader_parameter(key, fixed[key])
	show_drive()


## Steps an own drive on this frame's values and shows it: the same frame's input is on screen this frame.
func bend(values: BendDrive.Values, dt: float) -> void:
	drive.step(values, dt)
	show_drive()


## Shows the drive's current amounts (call once a frame on the pose that is up).
func show_drive() -> void:
	var now: Dictionary = amounts()
	for key: StringName in now:
		_material.set_shader_parameter(key, now[key])


## This frame's uniforms from the drive, in this pose's own pixels.
func amounts() -> Dictionary:
	var angles := PackedFloat32Array()
	for slot: int in _slots:
		angles.append(drive.fin_angles[slot] if slot >= 0 else 0.0)
	return {
		&"tail_angle": drive.tail_angle, &"fin_angle": angles, &"cheek_swell": drive.cheek_swell,
		&"eye_squash": drive.eye_squash, &"wave_amp": drive.wave_amp * radius, &"wave_phase": drive.wave_phase,
		&"body_scale": drive.body_scale,
	}


# A grid over the texture with the pivot at 0; a cell is kept when any paint is within the margin, so mipmapped
# sampling near an edge still lands on a triangle.
func _grid(image: Image, origin: Vector2, cfg: Dictionary) -> ArrayMesh:
	var cell: int = int(cfg["cell_px"])
	var size := Vector2(image.get_size())
	var cols: int = ceili(size.x / cell)
	var rows: int = ceili(size.y / cell)
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for y: int in rows + 1:
		for x: int in cols + 1:
			var at := Vector2(minf(x * cell, size.x), minf(y * cell, size.y))
			points.append(at - origin)
			uvs.append(at / size)
	rest_points = points
	rest_uvs = uvs
	var paint: PackedByteArray = _painted_cells(image, cell, cols, rows)
	var reach: int = ceili(float(cfg["keep_margin_px"]) / cell)
	var indices := PackedInt32Array()
	for y: int in rows:
		for x: int in cols:
			if not _near_paint(paint, cols, rows, Vector2i(x, y), reach):
				continue
			var i: int = y * (cols + 1) + x
			indices.append_array([i, i + 1, i + cols + 2, i, i + cols + 2, i + cols + 1])
	triangles = int(indices.size() / 3.0)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


# 1 per grid cell holding any pixel with alpha above 0.
static func _painted_cells(image: Image, cell: int, cols: int, rows: int) -> PackedByteArray:
	var rgba: Image = image.get_region(Rect2i(Vector2i.ZERO, image.get_size()))
	rgba.clear_mipmaps()
	rgba.convert(Image.FORMAT_RGBA8)
	var bytes: PackedByteArray = rgba.get_data()
	var w: int = rgba.get_width()
	var out := PackedByteArray()
	out.resize(cols * rows)
	for y: int in rgba.get_height():
		var row: int = floori(float(y) / cell) * cols
		for x: int in w:
			if bytes[(y * w + x) * 4 + 3] > 0:
				out[row + floori(float(x) / cell)] = 1
	return out


static func _near_paint(paint: PackedByteArray, cols: int, rows: int, at: Vector2i, reach: int) -> bool:
	for y: int in range(maxi(0, at.y - reach), mini(rows, at.y + reach + 1)):
		for x: int in range(maxi(0, at.x - reach), mini(cols, at.x + reach + 1)):
			if paint[y * cols + x] == 1:
				return true
	return false


static func _point(values: Array, origin: Vector2) -> Vector2:
	return Vector2(float(values[0]), float(values[1])) - origin
