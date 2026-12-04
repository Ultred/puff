class_name BubbleStream
extends RefCounted
## Sets of bubbles placed ahead of Puff by a seeded generator; they stay in the world until gulped or passed.

## World positions (x includes distance); Puff's gulp pulls them in place.
var positions: Array[Vector2] = []
var radii: PackedFloat32Array = PackedFloat32Array()
## Where each bubble was before the last step, so a view can blend between steps.
var previous: Array[Vector2] = []
## Which set each bubble belongs to, so gulping a whole set can be rewarded.
var set_ids: PackedInt32Array = PackedInt32Array()

var _rng: RandomNumberGenerator
var _formation: Formation
var _next_x: float
var _sets_made: int = 0
var _left_in_set: Dictionary[int, int] = {}
var _finished_sets: int = 0
var _first_y: float
var _first_shape: StringName
var _ahead: float
var _behind: float
var _radius_min: float
var _radius_max: float
var _gap_min: float
var _gap_max: float


func _init(tuning: TuningData, rng: RandomNumberGenerator) -> void:
	_rng = rng
	_formation = Formation.new(tuning, rng)
	_next_x = tuning.num("bubbles.first_x")
	_first_y = tuning.num("bubbles.first_y")
	_first_shape = StringName(tuning.text("formations.first"))
	_ahead = tuning.num("bubbles.spawn_ahead_px")
	_behind = tuning.num("bubbles.drop_behind_px")
	_radius_min = tuning.num("bubbles.radius_min")
	_radius_max = tuning.num("bubbles.radius_max")
	_gap_min = tuning.num("bubbles.set_gap_min")
	_gap_max = tuning.num("bubbles.set_gap_max")


## Call before each step: remembers the positions the step then moves.
func mark_step() -> void:
	previous = positions.duplicate()


## Fills the stretch ahead of `distance` and drops bubbles left behind it.
func advance(distance: float) -> void:
	while _next_x - distance < _ahead:
		_add_set()
	for i: int in range(positions.size() - 1, -1, -1):
		if positions[i].x - distance < -_behind:
			# A set that lost a bubble this way can no longer be finished.
			_left_in_set.erase(set_ids[i])
			_remove_at(i)


## Takes out the bubbles Puff swallowed (indices into positions).
func remove(indices: PackedInt32Array) -> void:
	var order: PackedInt32Array = indices.duplicate()
	order.sort()
	for k: int in range(order.size() - 1, -1, -1):
		_swallowed_from(set_ids[order[k]])
		_remove_at(order[k])


## How many sets were gulped whole since the last call (each earns Score.full_set).
func take_finished_sets() -> int:
	var finished: int = _finished_sets
	_finished_sets = 0
	return finished


func _add_set() -> void:
	# The first set is a plain line at mid-height, so a new player meets it without swimming.
	var points: Array[Vector2]
	if _sets_made == 0:
		points = _formation.make(_first_shape, _next_x, _first_y)
	else:
		points = _formation.make(Formation.PICK, _next_x)
	for at: Vector2 in points:
		positions.append(at)
		previous.append(at)
		radii.append(Rng.between(_rng, _radius_min, _radius_max))
		set_ids.append(_sets_made)
	_left_in_set[_sets_made] = points.size()
	_sets_made += 1
	_next_x += Rng.between(_rng, _gap_min, _gap_max)


func _swallowed_from(set_id: int) -> void:
	if not _left_in_set.has(set_id):
		return
	_left_in_set[set_id] -= 1
	if _left_in_set[set_id] <= 0:
		_left_in_set.erase(set_id)
		_finished_sets += 1


func _remove_at(i: int) -> void:
	positions.remove_at(i)
	previous.remove_at(i)
	radii.remove_at(i)
	set_ids.remove_at(i)
