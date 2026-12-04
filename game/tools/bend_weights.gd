extends SceneTree
## Writes every pose's bend weight map (data/bend.json "poses") to its assets path, plus a view of it over the pose
## in build/feel/ (red tail, green fins, blue cheek, grey rigid). Run after changing a mask or a pose:
## godot --headless --path game -s res://tools/bend_weights.gd  (then --import so the game sees the new PNGs)

const TuningScript := preload("res://autoload/tuning.gd")
const VIEW_DIR := "../build/feel"


func _initialize() -> void:
	var cfg: Dictionary = TuningScript.load_all().table("bend")
	var views: String = ProjectSettings.globalize_path("res://").path_join(VIEW_DIR).simplify_path()
	DirAccess.make_dir_recursive_absolute(views)
	for key: String in (cfg["poses"] as Dictionary).keys():
		var parts: PackedStringArray = key.split("/")
		var entry: Dictionary = BendWeights.pose_entry(parts[0], parts[1])
		var rig: Dictionary = cfg["poses"][key]
		var source: Image = (load(String(entry["texture"])) as Texture2D).get_image()
		source.clear_mipmaps()
		source.convert(Image.FORMAT_RGBA8)
		var started: int = Time.get_ticks_msec()
		var map: Image = BendWeights.build(source, rig, cfg["weights"])
		var out: String = ProjectSettings.globalize_path(String(rig["weights"]))
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		map.save_png(out)
		_view(source, map).save_png(views.path_join("weights_%s_%s.png" % [parts[0], parts[1]]))
		print("%s: %dx%d weights in %d ms -> %s" % [key, map.get_width(), map.get_height(),
			Time.get_ticks_msec() - started, out])
	quit(0)


# The pose at half brightness with each region tinted by its weight, so a mask can be checked by eye.
func _view(source: Image, map: Image) -> Image:
	var view: Image = source.duplicate()
	var weights: Image = map.duplicate()
	weights.resize(source.get_width(), source.get_height(), Image.INTERPOLATE_BILINEAR)
	for y: int in view.get_height():
		for x: int in view.get_width():
			var w: Color = weights.get_pixel(x, y)
			var paint: Color = source.get_pixel(x, y)
			var base := Color(1, 1, 1).lerp(paint, paint.a).lerp(Color(1, 1, 1), 0.5)
			var tint: Color = base.lerp(Color(0.9, 0.1, 0.1), w.r * 0.7).lerp(Color(0.1, 0.75, 0.1), w.g * 0.7)
			tint = tint.lerp(Color(0.15, 0.3, 0.95), w.b * 0.5).lerp(Color(0.35, 0.35, 0.35), (1.0 - w.a) * 0.7)
			view.set_pixel(x, y, tint)
	return view
