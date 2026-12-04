class_name BubbleStream
extends RefCounted
## The bubble sets the generator asked for (its "bubble" spawn requests); they stay until gulped or passed.

## The spawn request kind that is a bubble set (core/run/README.md), not a PickupField kind.
const KIND := &"bubble"

## World positions (x includes distance); Puff's gulp pulls them in place.
var positions: Array[Vector2] = []
var radii: PackedFloat32Array = PackedFloat32Array()
## Where each bubble was before the last step, so a view can blend between steps.
var previous: Array[Vector2] = []
## Which set each bubble belongs to, so gulping a whole set can be rewarded.
var set_ids: PackedInt32Array = PackedInt32Array()
## How many sets it has been given.
var sets_made: int = 0

var _rng: RandomNumberGenerator
var _formation: Formation
var _left_in_set: Dictionary[int, int] = {}
var _finished_sets: int = 0
var _behind: float
var _radius_min: float
var _radius_max: float


func _init(tuning: TuningData, rng: RandomNumberGenerator) -> void:
	_rng = rng
	_formation = Formation.new(tuning, rng)
	_behind = tuning.num("field.drop_behind_px")
	_radius_min = tuning.num("bubbles.radius_min")
	_radius_max = tuning.num("bubbles.radius_max")


## Call before each step: remembers the positions the step then moves.
func mark_step() -> void:
	previous = positions.duplicate()


## One "bubble" spawn request: a whole set in its formation at x, centred on y when given.
func add_set(request: Dictionary) -> void:
	var x: float = float(request[PickupField.KEY_X])
	var y: float = float(request.get(PickupField.KEY_Y, NAN))
	var points: Array[Vector2] = _formation.make(StringName(request[PickupField.KEY_FORMATION]), x, y)
	for at: Vector2 in points:
		positions.append(at)
		previous.append(at)
		radii.append(Rng.between(_rng, _radius_min, _radius_max))
		set_ids.append(sets_made)
	_left_in_set[sets_made] = points.size()
	sets_made += 1


## Drops the bubbles Puff left behind `distance`.
func drop_passed(distance: float) -> void:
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
