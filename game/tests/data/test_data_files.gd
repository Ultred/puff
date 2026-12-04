extends GutTest


func test_every_data_file_is_a_json_object() -> void:
	var files: PackedStringArray = DirAccess.get_files_at(Tuning.DATA_DIR)
	var json_files: int = 0
	for file: String in files:
		if file.get_extension() != "json":
			continue
		json_files += 1
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(Tuning.DATA_DIR + file))
		assert_true(parsed is Dictionary, "%s should parse to an object" % file)
	assert_gt(json_files, 0, "no data files found")


func test_the_field_matches_the_design_space() -> void:
	var field: TuningData = Tuning.load_all()
	assert_eq(field.num("field.width"), 960.0)
	assert_eq(field.num("field.height"), 540.0)
	assert_lt(field.num("field.puff_x"), field.num("field.width") * 0.5)
	assert_lt(field.num("field.surface_y"), field.num("field.height"))


func test_every_cue_names_a_real_event() -> void:
	var names: Array = Events.new().get_script().get_script_constant_map().values()
	for name: String in Tuning.load_all().table("cues.events"):
		assert_has(names, StringName(name), "cues.json names an unknown event %s" % name)


func test_the_floor_sits_between_the_surface_and_the_bottom() -> void:
	var field: TuningData = Tuning.load_all()
	assert_lt(field.num("field.surface_y"), field.num("field.floor_y"))
	assert_lt(field.num("field.floor_y"), field.num("field.height"))
