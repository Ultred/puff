extends Node
## Loads game/data/*.json once; core gets the TuningData, tests and the sim use load_all() too.

const DATA_DIR := "res://data/"

var data: TuningData = load_all()


static func load_all() -> TuningData:
	var merged: Dictionary = {}
	for file: String in DirAccess.get_files_at(DATA_DIR):
		if file.get_extension() != "json":
			continue
		var text: String = FileAccess.get_file_as_string(DATA_DIR + file)
		var parsed: Variant = JSON.parse_string(text)
		assert(parsed is Dictionary, "data/%s is not a JSON object" % file)
		merged[file.get_basename()] = parsed
	return TuningData.new(merged)
