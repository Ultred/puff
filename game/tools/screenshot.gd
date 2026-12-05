class_name Screenshot
extends RefCounted
## Probe: when the game is started with `-- --shot=<path>`, saves the window after `frames` frames (or --frames=N)
## and quits.
## Run in the foreground with a timeout, e.g.
## timeout 60 godot --path game res://tools/previews/hud_preview.tscn -- --shot=../build/ui/hud.png


static func capture_if_asked(node: Node, frames: int) -> void:
	var path: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			path = arg.trim_prefix("--shot=")
		elif arg.begins_with("--frames="):
			frames = arg.trim_prefix("--frames=").to_int()
	if path == "":
		return
	for i: int in frames:
		await node.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var target: String = path if path.is_absolute_path() else ProjectSettings.globalize_path("res://").path_join(path)
	DirAccess.make_dir_recursive_absolute(target.get_base_dir())
	node.get_viewport().get_texture().get_image().save_png(target.simplify_path())
	print("saved %s" % target.simplify_path())
	node.get_tree().quit()
