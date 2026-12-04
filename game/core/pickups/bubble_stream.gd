class_name BubbleStream
extends RefCounted
## Sets of bubbles placed ahead of Puff by a seeded generator; they stay in the world until gulped or passed.

## World positions (x includes distance); Puff's gulp pulls them in place.
var positions: Array[Vector2] = []
var radii: PackedFloat32Array = PackedFloat32Array()
## Where each bubble was before the last step, so a view can blend between steps.
var previous: Array[Vector2] = []

var _rng: RandomNumberGenerator
var _next_x: float
var _sets_made: int = 0
var _first_y: float
var _ahead: float
var _behind: float
var _set_size: int
var _spacing: float
var _wave: float
var _wave_step: float
var _radius_min: float
var _radius_max: float
var _y_min: float
var _y_max: float
var _gap_min: float
var _gap_max: float


func _init(tuning: TuningData, rng: RandomNumberGenerator) -> void:
	_rng = rng
	_next_x = tuning.num("bubbles.first_x")
	_first_y = tuning.num("bubbles.first_y")
	_ahead = tuning.num("bubbles.spawn_ahead_px")
	_behind = tuning.num("bubbles.drop_behind_px")
	_set_size = tuning.whole("bubbles.set_size")
	_spacing = tuning.num("bubbles.spacing_px")
	_wave = tuning.num("bubbles.wave_px")
	_wave_step = tuning.num("bubbles.wave_step")
	_radius_min = tuning.num("bubbles.radius_min")
	_radius_max = tuning.num("bubbles.radius_max")
	_y_min = tuning.num("bubbles.y_min")
	_y_max = tuning.num("bubbles.y_max")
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
			_remove_at(i)


## Takes out the bubbles Puff swallowed (indices into positions).
func remove(indices: PackedInt32Array) -> void:
	var order: PackedInt32Array = indices.duplicate()
	order.sort()
	for k: int in range(order.size() - 1, -1, -1):
		_remove_at(order[k])


func _add_set() -> void:
	# The first set sits at mid-height so a new player meets it without swimming.
	var y: float = _first_y if _sets_made == 0 else Rng.between(_rng, _y_min, _y_max)
	for i: int in _set_size:
		var at := Vector2(_next_x + i * _spacing, y + sin(i * _wave_step) * _wave)
		positions.append(at)
		previous.append(at)
		radii.append(Rng.between(_rng, _radius_min, _radius_max))
	_sets_made += 1
	_next_x += Rng.between(_rng, _gap_min, _gap_max)


func _remove_at(i: int) -> void:
	positions.remove_at(i)
	previous.remove_at(i)
	radii.remove_at(i)
