class_name ShotUtil
extends RefCounted
## Shared by the screenshot probes that stage the real run (tools/*_shots.gd): start the run, keep it going with no
## generator picks, place hazards and pickups ahead of Puff, and save the screen.


## The run scene, added under `root`.
static func start_run(root: Window) -> Node:
	var run: Node = (load("res://scenes/run/run.tscn") as PackedScene).instantiate()
	root.add_child(run)
	return run


## Each frame: no generator picks, full O2, and a shield while `shielded`, so a staged scene plays out undisturbed;
## swim_y >= 0 also holds Puff at that height.
static func hold(run: Node, shielded: bool, swim_y: float = -1.0) -> void:
	var world: Variant = run.get("_world")
	world.get("generator").set("next_x", 1.0e9)
	world.get("model").set("has_shield", shielded)
	world.get("model").get("oxygen").set("level", world.get("model").get("oxygen").get("capacity"))
	if swim_y >= 0.0:
		world.get("model").get("swim").set("y", swim_y)


## The world x `dx` ahead of Puff.
static func ahead(run: Node, dx: float) -> float:
	var model: Variant = run.get("_world").get("model")
	return float(model.get("distance")) + float(model.get("puff_x")) + dx


static func hazard(run: Node, kind: StringName, dx: float, args: Dictionary) -> Hazard:
	var field: HazardField = run.get("_world").get("field")
	var tuning: TuningData = run.get_tree().root.get_node("Tuning").get("data")
	var h: Hazard = HazardRegistry.make(tuning, kind, ahead(run, dx), 99, args, field, RandomNumberGenerator.new())
	field.add(h)
	return h


## Saves the screen after this frame draws to `out` (relative to game/, e.g. "../build/x/") + name + ".png".
static func shot(root: Window, out: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	var target: String = ProjectSettings.globalize_path("res://").path_join(out + name + ".png").simplify_path()
	DirAccess.make_dir_recursive_absolute(target.get_base_dir())
	root.get_viewport().get_texture().get_image().save_png(target)
