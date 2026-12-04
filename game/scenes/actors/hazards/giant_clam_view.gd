class_name GiantClamView
extends HazardView
## The giant clam's rule drawn as the Chef's trap (data "trap": cut pieces in assets/hazards/anim/anims.json): two
## wooden jaws placed by the core's live gap, the top jaw's teeth on its top edge and the bottom jaw's on its bottom
## edge. Each jaw is part of a solid cage: cap at the surface + whole cage sections + top jaw; bottom jaw + sections +
## foot in the sand. The sections hang from the jaws, so they slide with them as the gap closes. When it shuts, the
## snapped pair takes the jaws' place with a small shake, then the bounce, then it holds shut. Darkened once smashed;
## while it closes, a dashed line leads to the pearl inside.

var clam: GiantClam:
	get:
		return item as GiantClam

var _trap: Dictionary
var _jaw: float
var _cage: float
var _rig: Node2D
var _top_cage: TileColumn
var _bottom_cage: TileColumn
var _cap: Sprite2D
var _foot: Sprite2D
var _top: Sprite2D
var _bottom: Sprite2D
var _snaps: Array[Sprite2D] = []
var _shut_t: float = -1.0


func _build() -> void:
	_trap = FrameAnim.anim(Tuning.data.text(_path + "trap"))
	var bottom: Dictionary = _trap["bottom_jaw"]
	_jaw = look("width_px") / float(bottom["width"])
	_rig = Node2D.new()
	_rig.show_behind_parent = true
	add_child(_rig)
	if _trap.has("section"):
		var section: Dictionary = _trap["section"]
		_cage = _jaw * float(section["scale"])
		_top_cage = add_column(section, _cage, float(section["centre_x"]), _rig)
		_bottom_cage = add_column(section, _cage, float(section["centre_x"]), _rig)
		_cap = _piece("cap", _cage, "surface_y")
		_foot = _piece("foot", _cage, "floor_y")
	_top = _piece("top_jaw", _jaw, "teeth_y")
	_bottom = _piece("bottom_jaw", _jaw, "teeth_y")
	for key: String in _trap["snap"]:
		_snaps.append(_piece(key, _jaw, "bite_y"))
		_snaps[-1].visible = false


## A piece hung on its centre across and the row `row` names; one with a rope down the cage's side is shifted so its
## rope runs on from the sections' rope.
func _piece(key: String, logic_per_px: float, row: String) -> Sprite2D:
	var entry: Dictionary = _trap[key]
	var sprite: Sprite2D = add_piece(entry, logic_per_px, Vector2(float(entry["centre_x"]), float(entry[row])), _rig)
	if entry.has("rope_x") and _trap.has("section"):
		var section: Dictionary = _trap["section"]
		var rope: float = (float(section["rope_x"]) - float(section["centre_x"])) * _cage
		sprite.position.x = rope - (float(entry["rope_x"]) - float(entry["centre_x"])) * logic_per_px
	return sprite


func _animate(dt: float) -> void:
	_rig.modulate = Color.WHITE.darkened(look("smashed_dark")) if clam.smashed else Color.WHITE
	if _shut_t < 0.0 and clam.closing and clam.gap <= clam.min_gap:
		_shut_t = 0.0
	var joins: Vector2 = _show_jaws() if _shut_t < 0.0 else _show_snap(dt)
	if _top_cage != null:
		_show_cage(joins)


## The open jaws on the gap's edges; returns the rows (view space) where the top cage ends and the bottom one starts.
func _show_jaws() -> Vector2:
	var half: float = clam.gap * 0.5
	_top.position.y = -half
	_bottom.position.y = half
	var top: Dictionary = _trap["top_jaw"]
	var bottom: Dictionary = _trap["bottom_jaw"]
	return Vector2(-half - (float(top["teeth_y"]) - float(top["join_y"])) * _jaw,
			half + (float(bottom["join_y"]) - float(bottom["teeth_y"])) * _jaw)


## The snapped pair, shaking, then the bounce, then the snapped pair again, its bite on the gap's middle.
func _show_snap(dt: float) -> Vector2:
	_shut_t += dt
	var snap_s: float = look("snap_s")
	var pick: int = 1 if _shut_t >= snap_s and _shut_t < snap_s + look("bounce_s") else 0
	var shake: float = 0.0
	if _shut_t < snap_s:
		shake = sin(_shut_t * TAU * look("shake_hz")) * look("shake_px") * (1.0 - _shut_t / snap_s)
	_top.visible = false
	_bottom.visible = false
	for i: int in _snaps.size():
		_snaps[i].visible = i == pick
	_snaps[pick].offset.x = -float(_trap[_trap["snap"][pick]]["centre_x"]) + shake / _jaw
	var entry: Dictionary = _trap[_trap["snap"][pick]]
	var bite: float = float(entry["bite_y"])
	return Vector2((float(entry["top_join"]) - bite) * _jaw, (float(entry["bottom_join"]) - bite) * _jaw)


## Cap at the surface and sections down to the top jaw; sections from the bottom jaw down to the foot in the sand.
func _show_cap_and_foot() -> Vector2:
	var cap: Dictionary = _trap["cap"]
	var foot: Dictionary = _trap["foot"]
	_cap.position.y = clam.surface_y - hazard.y + look("cap_dip_px")
	_foot.position.y = clam.floor_y - hazard.y + look("foot_sink_px")
	return Vector2(_cap.position.y + (float(cap["join_y"]) - float(cap["surface_y"])) * _cage,
			_foot.position.y + (float(foot["join_y"]) - float(foot["floor_y"])) * _cage)


func _show_cage(joins: Vector2) -> void:
	var ends: Vector2 = _show_cap_and_foot()
	# The sections run a little under the jaws, cap and foot, so no gap opens at a join.
	var tuck: float = look("overlap_px")
	# Each join sits under a slat: the tile's slat-foot outline lands on the jaw's.
	var outline: float = float(_trap["section"]["outline_row"]) * _cage
	_top_cage.show_band(ends.x - tuck, joins.x + tuck, joins.x - outline)
	_bottom_cage.show_band(joins.y - tuck, ends.y + tuck, joins.y - outline)


func _draw() -> void:
	if not clam.closing or hazard.phase == Hazard.Phase.DONE:
		return
	var dash: float = look("dash_px")
	var x: float = -look("line_px")
	while x < 0.0:
		draw_line(Vector2(x, 0.0), Vector2(minf(x + dash, 0.0), 0.0), tint("line"), outline() * 1.5, true)
		x += dash * 2.0
