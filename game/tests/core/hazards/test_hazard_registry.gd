extends GutTest
## Every hazard kind in data has a class and every class has data, so the generator can build anything it names.

const Kit := preload("res://tests/core/hazards/hazard_kit.gd")


func test_every_kind_in_data_has_a_class_and_every_class_has_data() -> void:
	var kinds: Array = Kit.tuning().table("hazards.kinds").keys()
	var classes: Array[StringName] = HazardRegistry.classes().keys()
	assert_eq(kinds.size(), classes.size())
	for kind: String in kinds:
		assert_has(classes, StringName(kind))


func test_every_pattern_the_picks_and_opening_name_exists() -> void:
	var patterns: Dictionary = Kit.tuning().table("generator.patterns")
	var named: Array = [Kit.tuning().text("generator.crowded_pattern")]
	for pick: Dictionary in Kit.tuning().list("generator.picks"):
		named.append(pick["pattern"])
	for item: Dictionary in Kit.tuning().list("opening.script"):
		named.append(item["pattern"])
	for pattern: Dictionary in patterns.values():
		named.append_array(pattern.get("one_of", []))
	for name: String in named:
		assert_true(patterns.has(name), "pattern %s" % name)
