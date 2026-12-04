class_name Generator
extends RefCounted
## Places the run ahead of Puff with a seeded RNG: the scripted opening, then weighted random picks and combos.
## Hazards go straight into the HazardField; pickups come back as spawn requests (see README.md, "Spawn requests").

## Picks placed so far (the opening counts).
var made: int = 0
## World x where the next pick goes.
var next_x: float
## Every pattern placed, in order.
var history: Array[StringName] = []

var _rng: RandomNumberGenerator
var _opening: Opening
var _picks: GeneratorPicks
var _placer: GeneratorPlacer
var _spacing: GeneratorSpacing
var _ahead: float
var _crowded_pattern: StringName
var _gap: Dictionary


func _init(tuning: TuningData, rng: RandomNumberGenerator) -> void:
	_rng = rng
	_opening = Opening.new(tuning)
	_picks = GeneratorPicks.new(tuning)
	_placer = GeneratorPlacer.new(tuning, rng)
	_spacing = GeneratorSpacing.new(tuning)
	next_x = tuning.num("generator.first_x")
	_ahead = tuning.num("generator.ahead_px")
	_crowded_pattern = StringName(tuning.text("generator.crowded_pattern"))
	_gap = tuning.table("generator.gap")


## Call each fixed step after Puff's: fills the stretch ahead and returns the pickup spawn requests it placed.
func advance(puff: PuffModel, field: HazardField) -> Array[Dictionary]:
	var requests: Array[Dictionary] = []
	while next_x - puff.distance < _ahead:
		_place_next(puff, field, requests)
	return requests


func _place_next(puff: PuffModel, field: HazardField, requests: Array[Dictionary]) -> void:
	var x: float = next_x
	var scripted: bool = _opening.covers(made)
	var pattern: StringName = _opening.pattern(made) if scripted else _picks.choose(made, puff, field, _rng)
	var formation: String = _opening.formation(made) if scripted else ""
	made += 1
	pattern = _placer.one_of(pattern)
	var hazards: Array[Hazard] = []
	var placed: Array[Dictionary] = []
	var after: float = _placer.place(pattern, x, made, formation, field, hazards, placed)
	var span: Vector2 = _spacing.span_of(hazards)
	if not scripted and _spacing.crowded(span, puff, field):
		pattern = _crowded_pattern
		hazards.clear()
		placed.clear()
		after = _placer.place(pattern, x, made, formation, field, hazards, placed)
		span = _spacing.span_of(hazards)
	_spacing.claim(made, span)
	_picks.note(_placer.marks(pattern), made)
	for hazard: Hazard in hazards:
		field.add(hazard)
	requests.append_array(placed)
	history.append(pattern)
	next_x = x + _next_gap(puff) * _placer.gap_scale(pattern) + after


## The prototype's spacing: wider at speed, tighter deeper into the run, roomier in the opening.
func _next_gap(puff: PuffModel) -> float:
	var level: float = clampf(puff.distance / float(_gap["level_px"]), 0.0, 1.0)
	var speed_scale: float = pow(puff.ramp.at(puff.distance) / float(_gap["speed_ref"]), float(_gap["speed_power"]))
	var gap: float = Rng.between(_rng, float(_gap["min"]), float(_gap["max"])) * speed_scale
	gap *= 1.0 - float(_gap["level_shrink"]) * level
	if made < int(_gap["early_until"]):
		gap *= float(_gap["early_scale"])
	return gap
