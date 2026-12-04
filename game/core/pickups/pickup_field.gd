class_name PickupField
extends RefCounted
## The pickups in the run: spawned from the generator's requests, taken when Puff reaches them, dropped once passed.

## Spawn request keys (see core/run/README.md).
const KEY_KIND := &"kind"
const KEY_X := &"x"
const KEY_Y := &"y"
const KEY_FORMATION := &"formation"

var pickups: Array[Pickup] = []

var _tuning: TuningData
var _formation: Formation
var _behind: float


func _init(tuning: TuningData, rng: RandomNumberGenerator) -> void:
	_tuning = tuning
	_formation = Formation.new(tuning, rng)
	_behind = tuning.num("pickups.drop_behind_px")


## {kind, x, y} is one pickup; with "formation" (an id or "pick") it is a set of that kind in the shape,
## centred on y when given. Returns what it added, so a clam can keep its pearl.
func spawn(request: Dictionary) -> Array[Pickup]:
	var kind := StringName(request[KEY_KIND])
	var x: float = float(request[KEY_X])
	var y: float = float(request.get(KEY_Y, NAN))
	var points: Array[Vector2] = [Vector2(x, y)]
	if request.has(KEY_FORMATION):
		points = _formation.make(StringName(request[KEY_FORMATION]), x, y)
	var added: Array[Pickup] = []
	for at: Vector2 in points:
		added.append(PickupRegistry.make(_tuning, kind, at))
	pickups.append_array(added)
	return added


## Takes what Puff reaches this step and drops what it left behind; returns the pickups taken this step.
func step(puff: PuffModel, score: Score, stats: RunStats) -> Array[Pickup]:
	var taken: Array[Pickup] = []
	for pickup: Pickup in pickups:
		if pickup.try_take(puff, score, stats):
			taken.append(pickup)
	for i: int in range(pickups.size() - 1, -1, -1):
		if pickups[i].position.x - puff.distance < -_behind:
			pickups.remove_at(i)
	return taken
