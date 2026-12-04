class_name Hazard
extends RefCounted
## One obstacle in a run: it waits, warns, can hit, then is done. Its numbers are data/hazards.json under kinds.<id>.

enum Phase { WAIT, WARN, ACTIVE, DONE, GONE }

## Its warning started (marker, shadow, reach zone, creak); `first` is true the first time this kind warns in a run.
const WARNED := &"hazard_warned"
## It struck (lunge, dive, snap shut, growl): sound and shake only.
const STRUCK := &"hazard_struck"
## It reached Puff: the run calls PuffModel.hit(), and if `lose_linked`, loses the pickups placed with it.
const HIT := &"hazard_hit"
## Puff beat it: `points` (Score.add), `award` (Score.award), `stats`, and kind extras (`push_vy`, `lose_linked`).
const BEATEN := &"hazard_beaten"

const KEY_HAZARD := &"hazard"
const KEY_OUTCOME := &"outcome"
const KEY_LINK := &"link"
const KEY_FIRST := &"first"

var kind: StringName
## World position (x includes distance), like pickups.
var x: float = 0.0
var y: float = 0.0
var phase: Phase = Phase.WAIT
## The generator's pick it came from; pickups placed with it carry the same link.
var group: int = 0
## Counts toward the at-most-3-at-once fairness rule (every kind but a bonus).
var threat: bool = true

var _tuning: TuningData
var _path: String


func setup(tuning: TuningData, kind_id: StringName, at_x: float, group_id: int, args: Dictionary, field: HazardField,
		rng: RandomNumberGenerator) -> void:
	_tuning = tuning
	kind = kind_id
	x = at_x
	group = group_id
	_path = "hazards.kinds.%s." % kind_id
	threat = tuning.flag(_path + "threat")
	_configure(args, field, rng)


## One fixed step, after Puff's own step this frame.
func step(_dt: float, _puff: PuffModel, _field: HazardField) -> void:
	assert(false, "%s says how it moves and hits" % kind)


func threatens() -> bool:
	return threat and (phase == Phase.WARN or phase == Phase.ACTIVE)


func can_hit() -> bool:
	return phase == Phase.ACTIVE


## Spawn requests for the pickup it holds (a clam's pearl, data "carries"), linked to it by group.
func carried() -> Array[Dictionary]:
	if not _tuning.has(_path + "carries"):
		return []
	return [{"kind": _tuning.text(_path + "carries"), "x": x, "y": y, "link": group}]


func num(key: String) -> float:
	return _tuning.num(_path + key)


func has_num(key: String) -> bool:
	return _tuning.has(_path + key)


## Sets itself up from the generator's resolved args (y, variant, min gap, ...).
func _configure(_args: Dictionary, _field: HazardField, _rng: RandomNumberGenerator) -> void:
	pass


func _screen_x(puff: PuffModel) -> float:
	return x - puff.distance


func _warn(field: HazardField) -> void:
	if phase != Phase.WAIT:
		return
	phase = Phase.WARN
	field.emit(WARNED, self, {KEY_FIRST: field.is_new(kind)})


## The warning time for this kind: longer the first time it strikes in a run.
func _warn_s(field: HazardField) -> float:
	return num("first_warn_s") if field.is_new(kind) else num("warn_s")


func _strike(field: HazardField) -> void:
	field.emit(STRUCK, self)


func _hit(field: HazardField, extra: Dictionary = {}) -> void:
	var data: Dictionary = _outcome(&"hit")
	data.merge(extra, true)
	field.emit(HIT, self, data)


func _beat(field: HazardField, outcome: StringName) -> void:
	var data: Dictionary = _outcome(outcome)
	data[KEY_OUTCOME] = outcome
	field.emit(BEATEN, self, data)


func _outcome(outcome: StringName) -> Dictionary:
	var path: String = "%soutcomes.%s" % [_path, outcome]
	return _tuning.table(path).duplicate(true) if _tuning.has(path) else {}


func _drop_when_behind(puff: PuffModel, field: HazardField) -> void:
	if _screen_x(puff) < -field.drop_behind_px:
		phase = Phase.GONE


## How close Puff's middle comes to a segment (an eel's body, a bird's beak).
static func _gap_to(at: Vector2, from: Vector2, to: Vector2) -> float:
	return at.distance_to(Geometry2D.get_closest_point_to_segment(at, from, to))
