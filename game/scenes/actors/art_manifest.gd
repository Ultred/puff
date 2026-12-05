class_name ArtManifest
extends RefCounted
## Reads one cut manifest (assets/**.json, written by an art/ cutting script) as a dictionary.


static func read(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert(parsed is Dictionary, "%s is missing or not an object: run its art/ cutting script" % path)
	return parsed
