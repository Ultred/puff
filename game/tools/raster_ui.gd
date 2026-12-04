extends SceneTree
## Rasterizes art/ui/svg/*.svg at the theme's art scale into assets/ui/*.png (lossless).
## Usage: godot --headless --path game -s res://tools/raster_ui.gd, then godot --headless --path game --import

const TuningScript := preload("res://autoload/tuning.gd")


func _init() -> void:
	var data: TuningData = TuningScript.load_all()
	var scale: float = data.num("theme.art.scale")
	var src: String = ProjectSettings.globalize_path("res://").path_join("../art/ui/svg").simplify_path()
	var dst: String = ProjectSettings.globalize_path(data.text("theme.art.dir"))
	DirAccess.make_dir_recursive_absolute(dst)
	for old: String in DirAccess.get_files_at(dst):
		if old.get_extension() == "png":
			DirAccess.remove_absolute(dst.path_join(old))
	var count: int = 0
	for file: String in DirAccess.get_files_at(src):
		if file.get_extension() != "svg":
			continue
		var image := Image.new()
		var err: Error = image.load_svg_from_string(FileAccess.get_file_as_string(src.path_join(file)), scale)
		if err != OK:
			push_error("could not read %s" % file)
			continue
		var png: String = dst.path_join(file.get_basename() + ".png")
		image.save_png(png)
		_import_lossless_with_mipmaps(png + ".import")
		count += 1
	print("rasterized %d SVGs at %sx into %s" % [count, scale, dst])
	quit()


## Lossless with mipmaps (CLAUDE.md, crisp art); Godot fills in the rest of a new .import file on the next import.
func _import_lossless_with_mipmaps(path: String) -> void:
	var text: String = FileAccess.get_file_as_string(path)
	if text == "":
		var lines: PackedStringArray = ["[remap]", "importer=\"texture\"", "type=\"CompressedTexture2D\"", "[params]",
			"compress/mode=0", "mipmaps/generate=true", ""]
		text = String.chr(10).join(lines)
	text = text.replace("mipmaps/generate=false", "mipmaps/generate=true")
	var out := FileAccess.open(path, FileAccess.WRITE)
	out.store_string(text)
