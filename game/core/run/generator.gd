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
var _crowded_pattern: StringName
# World x before which no new hazard pick may start: the last one's end plus gap.min_s of travel.
var _threat_clear_x: float = -INF
var _gap: Dictionary
var _tuning: TuningData
# A random hazard pick that came too soon and was kept for the next pick instead of dropped (heat.keep_soon).
var _deferred: StringName = &""


func _init(tuning: TuningData, rng: RandomNumberGenerator) -> void:
	_rng = rng
	_tuning = tuning
	_opening = Opening.new(tuning)
	_picks = GeneratorPicks.new(tuning)
	_placer = GeneratorPlacer.new(tuning, rng)
	_spacing = GeneratorSpacing.new(tuning)
	next_x = tuning.num("generator.first_x")
	_crowded_pattern = StringName(tuning.text("generator.crowded_pattern"))
	_gap = tuning.table("generator.gap")


## Call each fixed step after Puff's: fills the stretch ahead and returns the pickup spawn requests it placed.
func advance(puff: PuffModel, field: HazardField) -> Array[Dictionary]:
	var requests: Array[Dictionary] = []
	while next_x - puff.distance < field.planned_ahead(puff):
		_place_next(puff, field, requests)
	return requests


func _place_next(puff: PuffModel, field: HazardField, requests: Array[Dictionary]) -> void:
	var x: float = next_x
	var scripted: bool = _opening.covers(made)
	var pattern: StringName = _opening.pattern(made) if scripted else _picks.choose(made, puff, field, _rng)
	if not scripted and not _deferred.is_empty():
		pattern = _deferred
	_deferred = &""
	var formation: String = _opening.formation(made) if scripted else ""
	made += 1
	pattern = _placer.one_of(pattern)
	var hazards: Array[Hazard] = []
	var placed: Array[Dictionary] = []
	var widen: float = _placer.stretch(puff.speed)
	var after: float = _placer.place(pattern, x, made, formation, field, hazards, placed, widen)
	var span: Vector2 = _spacing.span_of(hazards, puff.speed)
	var soon: bool = span.x <= span.y and x < _threat_clear_x
	# Too soon after the last hazard at this speed, or over the cap: a random pick turns calm (the hotter the run, the
	# more often it is kept for the next pick, heat.keep_soon, so hazards stay dense), a scripted one waits.
	var again: bool = true
	if not scripted and (soon or _spacing.crowded(span, puff, field)):
		var keep: Array = _tuning.list("generator.heat.keep_soon")
		if soon and _rng.randf() < RunHeat.lerp_by(_tuning, puff.distance, keep[0], keep[1]):
			_deferred = pattern
		pattern = _crowded_pattern
	elif soon:
		x = _threat_clear_x
	else:
		again = false
	if again:
		hazards.clear()
		placed.clear()
		after = _placer.place(pattern, x, made, formation, field, hazards, placed, widen)
		span = _spacing.span_of(hazards, puff.speed)
	if span.x <= span.y:
		_threat_clear_x = span.y + puff.speed * float(_gap["min_s"])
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
	gap *= 1.0 - _tuning.num("generator.heat.gap_shrink") * RunHeat.at(_tuning, puff.distance)
	if made < int(_gap["early_until"]):
		gap *= float(_gap["early_scale"])
	return gap
