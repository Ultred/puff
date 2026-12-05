class_name GiantClamView
extends HazardView
## The giant clam's rule drawn as the Chef's trap (data "trap": cut pieces in assets/hazards/anim/anims.json): two
## wooden jaws placed by the core's live gap, the top jaw's teeth on its top edge and the bottom jaw's on its bottom
## edge. The top jaw is one of several drawings of it dropping (the manifest's "closing"), picked and dissolved by the
## live gap, so what is drawn is exactly what hits: at its minimum the jaws stay that far apart (with a small shake)
## and a small Puff threads them. Only when it catches Puff do the in-betweens with the teeth overlapping ("approach")
## play, then the snapped pair with a small shake, the bounce, and it holds shut. Each jaw is part of a solid cage:
## cap at the surface + whole cage sections + top jaw; bottom jaw + sections + foot in the sand. The sections hang
## from the jaws, so they slide with them as the gap closes. Darkened once smashed; while it closes, a dashed line
## leads to the pearl inside.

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
var _mound: Sprite2D
var _top: Sprite2D
var _tops: Array[Sprite2D] = []
var _bottom: Sprite2D
var _approach: Array[Sprite2D] = []
var _snaps: Array[Sprite2D] = []
var _shut_t: float = -1.0
var _strike_t: float = -1.0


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
	for key: String in _trap["closing"]:
		_tops.append(_piece(key, _jaw, "teeth_y"))
	_top = _tops[0]
	for key: String in _trap["approach"]:
		_approach.append(_piece(key, _jaw, "bite_y"))
		_approach[-1].visible = false
	_bottom = _piece("bottom_jaw", _jaw, "teeth_y")
	for key: String in _trap["snap"]:
		_snaps.append(_piece(key, _jaw, "bite_y"))
		_snaps[-1].visible = false
	add_smash()
	_build_mound()


## The sand mound the foot is set into: its dip's lowest point sits on the foot's bottom (a little above it), in front
## of the lowest slats, graded like the sand around it.
func _build_mound() -> void:
	var entry: Dictionary = _trap["mound"]
	var hinge := Vector2(float(entry["trough_x"]), float(entry["trough_y"]))
	_mound = add_piece(entry, look("mound_width_px") / float(entry["size"][0]), hinge)
	if SeaWorld.floor_grade != null:
		_mound.material = SeaWorld.floor_grade
	# The painting is brighter than the sand band it sits in.
	_mound.modulate = Color.WHITE.darkened(1.0 - look("mound_shade"))


## A piece hung on its centre across and the row `row` names; one with a rope down the cage's side is shifted so its
## rope runs on from the sections' rope.
func _piece(key: String, logic_per_px: float, row: String) -> Sprite2D:
	var entry: Dictionary = _trap[key]
	# A drawing that came out bigger than the open frame's is fitted down to its rim (the manifest's "fit").
	logic_per_px *= float(entry.get("fit", 1.0))
	var sprite: Sprite2D = add_piece(entry, logic_per_px, Vector2(float(entry["centre_x"]), float(entry[row])), _rig)
	if entry.has("rope_x") and _trap.has("section"):
		var section: Dictionary = _trap["section"]
		var rope: float = (float(section["rope_x"]) - float(section["centre_x"])) * _cage
		sprite.position.x = rope - (float(entry["rope_x"]) - float(entry["centre_x"])) * logic_per_px
	return sprite


func _animate(dt: float) -> void:
	var smash_at := Vector2(_foot.position.x, clam.floor_y - hazard.y + look("foot_sink_px") + look("smash.drop_px"))
	_rig.visible = not show_smash(smash_at, dt)
	if not _rig.visible:
		return
	_rig.modulate = Color.WHITE.darkened(look("smashed_dark")) if clam.smashed else Color.WHITE
	# It is drawn shut only when it really caught Puff; a Mega smash shows its own drawing instead.
	if _shut_t < 0.0 and clam.smashed and clam.beaten != Hazard.OUTCOME_SMASH:
		_shut_t = 0.0
	if _strike_t < 0.0 and clam.closing and clam.gap <= clam.min_gap:
		_strike_t = 0.0
	var joins: Vector2 = _show_jaws(dt) if _shut_t < 0.0 else _show_snap(dt)
	if _top_cage != null:
		_show_cage(joins)


## The open jaws on the gap's edges, the top one drawn as the pose the gap's share picks (a pose holds, then dissolves
## into the next over look("pose_blend") of the way), shaking a moment as it reaches its minimum; returns the rows
## (view space) where the top cage ends and the bottom one starts.
func _show_jaws(dt: float) -> Vector2:
	_rig.position.x = 0.0
	if _strike_t >= 0.0:
		_strike_t += dt
		_rig.position.x = _shake(_strike_t)
	var half: float = clam.gap * 0.5
	var open_share: float = clampf((clam.gap - clam.min_gap) / (clam.num("open_gap") - clam.min_gap), 0.0, 1.0)
	var at: float = (1.0 - open_share) * float(_tops.size() - 1)
	var low: int = mini(floori(at), _tops.size() - 2) if _tops.size() > 1 else 0
	var blend: float = look("pose_blend")
	var next: float = clampf((at - float(low) - 0.5 + blend * 0.5) / blend, 0.0, 1.0) if _tops.size() > 1 else 0.0
	var drop: float = 0.0
	for i: int in _tops.size():
		var weight: float = 1.0 if i == low else (next if i == low + 1 else 0.0)
		_tops[i].visible = i == low or weight > 0.0
		_tops[i].modulate.a = 1.0 if i == low else weight
		_tops[i].position.y = -half
		var top: Dictionary = _trap[_trap["closing"][i]]
		var share: float = (1.0 - next) if i == low else weight
		drop += share * (float(top["teeth_y"]) - float(top["join_y"])) * _jaw * float(top.get("fit", 1.0))
	_bottom.position.y = half
	var bottom: Dictionary = _trap["bottom_jaw"]
	return Vector2(-half - drop, half + (float(bottom["join_y"]) - float(bottom["teeth_y"])) * _jaw)


## The in-between drawings with the teeth overlapping, one after another, then the snapped pair shaking, then the
## bounce, then the snapped pair again, its bite on the gap's middle.
func _show_snap(dt: float) -> Vector2:
	_shut_t += dt
	var step: float = look("approach_s")
	var lead: float = step * float(_approach.size())
	_hide_open_jaws()
	if _shut_t < lead:
		return _show_pose(_approach, _trap["approach"], int(_shut_t / step), 0.0)
	var t: float = _shut_t - lead
	var snap_s: float = look("snap_s")
	var pick: int = 1 if t >= snap_s and t < snap_s + look("bounce_s") else 0
	_rig.position.x = 0.0
	return _show_pose(_snaps, _trap["snap"], pick, _shake(t))


# A sideways shake that dies away over snap_s.
func _shake(t: float) -> float:
	var snap_s: float = look("snap_s")
	if t >= snap_s:
		return 0.0
	return sin(t * TAU * look("shake_hz")) * look("shake_px") * (1.0 - t / snap_s)


func _hide_open_jaws() -> void:
	_bottom.visible = false
	for sprite: Sprite2D in _tops + _approach + _snaps:
		sprite.visible = false


## Shows the pose `pick` of a set of bite drawings (one visible), shaken sideways by `shake`; returns the cage's joins.
func _show_pose(sprites: Array[Sprite2D], keys: Array, pick: int, shake: float) -> Vector2:
	var entry: Dictionary = _trap[keys[pick]]
	var scale: float = _jaw * float(entry.get("fit", 1.0))
	sprites[pick].visible = true
	sprites[pick].offset.x = -float(entry["centre_x"]) + shake / scale
	var bite: float = float(entry["bite_y"])
	return Vector2((float(entry["top_join"]) - bite) * scale, (float(entry["bottom_join"]) - bite) * scale)


## Cap at the surface and sections down to the top jaw; sections from the bottom jaw down to the foot in the sand.
func _show_cap_and_foot() -> Vector2:
	var cap: Dictionary = _trap["cap"]
	var foot: Dictionary = _trap["foot"]
	_cap.position.y = clam.surface_y - hazard.y + look("cap_dip_px")
	_foot.position.y = clam.floor_y - hazard.y + look("foot_sink_px")
	_mound.position = Vector2(_foot.position.x, _foot.position.y - look("mound_up_px"))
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
