class_name GeneratorSpacing
extends RefCounted
## Keeps a run to at most max_threats encounters at once. Each placed encounter claims the stretch of Puff's travel
## in which it can warn or hit (from its lead at Puff's speed before its first hazard to tail_px after its last);
## a random pick that would overlap max_threats claims (what is out now counts too) is swapped for a calm one.

var _spans: Dictionary[int, Vector2] = {}
var _max: int
var _tuning: TuningData


func _init(tuning: TuningData) -> void:
	_tuning = tuning
	_max = tuning.whole("generator.max_threats")


## The stretch a pick's hazards claim, in Puff's world x (distance + puff_x); empty when none of them threaten.
func span_of(hazards: Array[Hazard], speed: float) -> Vector2:
	var span := Vector2(INF, -INF)
	for hazard: Hazard in hazards:
		if hazard.threat:
			span.x = minf(span.x, hazard.x - hazard.lead_px(speed))
			span.y = maxf(span.y, hazard.x + hazard.num("tail_px"))
	return span


## Too many claims overlap the new one, counting what is out now too (a chasing tiger, a diving bird).
func crowded(span: Vector2, puff: PuffModel, field: HazardField) -> bool:
	if span.x > span.y:
		return false
	_forget(puff.distance + puff.puff_x)
	var groups: Dictionary[int, bool] = field.threat_groups()
	for group: int in _spans:
		if _spans[group].x < span.y and span.x < _spans[group].y:
			groups[group] = true
	return groups.size() >= _max


func claim(group: int, span: Vector2) -> void:
	if span.x <= span.y:
		_spans[group] = span


func _forget(puff_at: float) -> void:
	for group: int in _spans.keys():
		if _spans[group].y < puff_at:
			_spans.erase(group)
