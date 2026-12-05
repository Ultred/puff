extends ShotRun
## Probe: plays the run with staged hazards, pickups and effects and saves screenshots of the cut art in place to
## build/art_in/. Windowed, e.g.
## timeout 120 godot --path game --resolution 960x540 --fixed-fps 60 -s res://tools/art_in_shots.gd

var _plan: Array = []


func _setup() -> void:
	out = "../build/art_in/"
	_plan = [
		[2, _stage_reef], [40, _shot.bind("reef_a")], [70, _shot.bind("reef_b")], [100, _shot.bind("reef_c")],
		[102, _stage_bands], [130, _shot.bind("bands_a")], [175, _shot.bind("bands_b")],
		[177, _stage_bird], [200, _shot.bind("bird_shadow")], [232, _shot.bind("bird_dive")],
		[236, _shot.bind("bird_up")],
		[240, _stage_fx], [246, _shot.bind("fx_a")], [262, _shot.bind("fx_b")],
	]
	var at: int = 264
	for key: String in ["boost", "mega_start", "gulp", "hazard_hit.jelly", "faint", "thud", "bonk"]:
		_plan.append([at, _puff_fx.bind(key)])
		_plan.append([at + 6, _shot.bind("fx_" + key.replace(".", "_"))])
		at += 40
	_plan.append([at, _quit])


func _step() -> void:
	ShotUtil.hold(run, frame < 250)
	while not _plan.is_empty() and int(_plan[0][0]) <= frame:
		(_plan.pop_front()[1] as Callable).call()


func _clear() -> void:
	var world: Variant = run.call("world")
	var field: Variant = world.get("field")
	var keep: Array[Hazard] = []
	for h: Hazard in field.get("hazards"):
		if h.kind == &"seabird":
			keep.append(h)
	field.set("hazards", keep)
	(world.get("pickups").get("pickups") as Array).clear()


func _hazard(kind: StringName, dx: float, args: Dictionary) -> Hazard:
	return ShotUtil.hazard(run, kind, dx, args)


func _pickup(kind: String, dx: float, y: float) -> void:
	var field: PickupField = run.call("world").get("pickups")
	field.spawn({"kind": kind, "x": ShotUtil.ahead(run, dx), "y": y})


func _stage_reef() -> void:
	_clear()
	_hazard(&"shark", 640, {"y": 200.0})
	_hazard(&"moray", 330, {})
	var clam: Hazard = _hazard(&"clam", 520, {"cy": 300.0})
	_pickup("clam_pearl", clam.x - ShotUtil.ahead(run, 0), 300.0)
	_hazard(&"jelly", 760, {"y": 150.0})
	for i: int in 5:
		_pickup("pearl", 120 + i * 34, 380.0 - i * 10)
	_pickup("o2_tank", 260, 120.0)
	_pickup("shield", 330, 200.0)
	_pickup("mega", 420, 130.0)
	var floor_x: float = 600.0
	_pickup("buried_pearl", floor_x, run.call("world").get("field").floor_at(ShotUtil.ahead(run, floor_x)))


func _stage_bands() -> void:
	_clear()
	_hazard(&"net", 250, {"variant": "full"})
	_hazard(&"net", 450, {"variant": "top"})
	_hazard(&"net", 650, {"variant": "bot"})
	_hazard(&"jelly", 360, {"y": 330.0})
	var tiger: Hazard = _hazard(&"tiger", -900, {})
	tiger.set("_state", 2)
	tiger.set("screen_x", -40.0)
	tiger.phase = Hazard.Phase.ACTIVE


func _stage_bird() -> void:
	_clear()
	var field: HazardField = run.call("world").get("field")
	for h: Hazard in field.hazards:
		if h.kind == &"seabird":
			h.x = ShotUtil.ahead(run, 300)
			h.y = field.surface_y
			h.set("beak_y", field.surface_y - h.num("start_above"))
			h.set("_state", 1)
			h.set("_t", 0.0)
			h.phase = Hazard.Phase.WARN


func _stage_fx() -> void:
	_clear()
	var fx: Variant = run.get_node("Fx")
	var at: float = 80.0
	for key: String in ["seabird.splash", "taken.pearl", "taken.mega", "taken.buried_pearl"]:
		fx.trigger(key, Vector2(ShotUtil.ahead(run, at), 260.0))
		at += 150.0
	fx.trigger("bonk")


func _puff_fx(key: String) -> void:
	run.get_node("Fx").call("trigger", key)


func _shot(name: String) -> void:
	await ShotUtil.shot(root, out, name)
	print("saved %s%s.png" % [out, name])


func _quit() -> void:
	quit()
