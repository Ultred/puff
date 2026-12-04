extends GutTest

var _data := TuningData.new({"puff": {"radius": 12.5, "lives": 3, "swap": true, "caps": {"a": 1}, "steps": [1, 2]}})


func test_reads_each_kind_by_dotted_path() -> void:
	assert_eq(_data.num("puff.radius"), 12.5)
	assert_eq(_data.whole("puff.lives"), 3)
	assert_true(_data.flag("puff.swap"))
	assert_eq(_data.table("puff.caps"), {"a": 1})
	assert_eq(_data.list("puff.steps"), [1, 2])


func test_has_tells_present_from_missing_without_failing() -> void:
	assert_true(_data.has("puff.caps.a"))
	assert_false(_data.has("puff.nope"))
	assert_false(_data.has("other.radius"))


func test_field_numbers_come_from_the_real_data_files() -> void:
	var loaded: TuningData = Tuning.load_all()
	assert_eq(loaded.num("field.puff_x"), 230.0)
	assert_eq(loaded.num("field.base_scroll_speed"), 265.0)
