extends GutTest
## The magnet is a look: it hops back and holds, chases only once core has taken the pickup, and arrives on Puff.

const TuningScript := preload("res://autoload/tuning.gd")
const DT := 1.0 / 60.0
const HOME := Vector2(300.0, 200.0)
const PUFF := Vector2(280.0, 200.0)


func _magnet() -> PickupMagnet:
	return PickupMagnet.new(TuningScript.load_all().table("views.pickups.pearl.magnet"), 1.0)


func _run(magnet: PickupMagnet, seconds: float, near: bool, taken: bool, lost: bool = false) -> void:
	for _i: int in roundi(seconds / DT):
		magnet.step(DT, HOME, PUFF, near, taken, lost)


func test_it_shies_back_away_from_puff_and_holds() -> void:
	var magnet: PickupMagnet = _magnet()
	_run(magnet, 0.2, true, false)
	assert_eq(magnet.phase, PickupMagnet.Phase.HOP)
	assert_gt(magnet.offset.x, 0.0, "it hops away from Puff, who is to its left")
	assert_almost_eq(magnet.offset.length(), TuningScript.load_all().num("views.pickups.pearl.magnet.hop_px"), 0.01)


func test_it_never_chases_without_core_taking_it() -> void:
	var magnet: PickupMagnet = _magnet()
	_run(magnet, 1.0, true, false)
	assert_eq(magnet.phase, PickupMagnet.Phase.HOP, "near Puff but not taken: it holds")
	_run(magnet, 1.0, false, false)
	assert_eq(magnet.phase, PickupMagnet.Phase.REST, "once Puff is away it settles")
	assert_lt(magnet.offset.length(), 0.05)


func test_a_taken_pickup_holds_then_chases_and_arrives_on_puff() -> void:
	var magnet: PickupMagnet = _magnet()
	var cfg: Dictionary = TuningScript.load_all().table("views.pickups.pearl.magnet")
	_run(magnet, float(cfg["hop_s"]) + float(cfg["hold_s"]) - 0.02, true, true)
	assert_eq(magnet.phase, PickupMagnet.Phase.HOP, "it holds the hop before it chases")
	_run(magnet, 0.06, true, true)
	assert_eq(magnet.phase, PickupMagnet.Phase.CHASE)
	_run(magnet, float(cfg["chase_s"]) + 0.05, true, true)
	assert_eq(magnet.phase, PickupMagnet.Phase.ARRIVED)
	assert_almost_eq((HOME + magnet.offset).distance_to(PUFF), 0.0, 0.5)
	assert_almost_eq(magnet.pop_scale(), float(cfg["pop_scale"]), 0.001)
