extends GutTest


func test_every_theme_colour_is_a_valid_html_colour() -> void:
	for name: String in UiTokens.data().table("theme.colors"):
		assert_true(Color.html_is_valid(UiTokens.text("colors." + name)), "theme colour %s is not a colour" % name)


func test_every_kit_piece_is_cut_and_its_margins_fit() -> void:
	# Bars are pills that only stretch sideways, so their margins may take the whole height.
	for piece: String in UiArt.pieces():
		var path: String = String(UiArt.entry(piece)["texture"])
		assert_true(ResourceLoader.exists(path), "%s missing: run art/ui_kit/cut_ui.py" % path)
		var size: Array = UiArt.entry(piece)["size"]
		var m: Array = UiArt.entry(piece).get("nine", [0, 0, 0, 0])
		assert_lt(m[0] + m[2], size[0], "%s margins wider than the piece" % piece)
		assert_lte(m[1] + m[3], size[1], "%s margins taller than the piece" % piece)


func test_gauge_strips_have_a_fill_span_inside_the_strip() -> void:
	for piece: StringName in [&"gauge_water", &"gauge_gold"]:
		var span: Vector2 = UiArt.fill_span(piece)
		assert_true(span.x >= 0.0 and span.y <= 1.0 and span.x < span.y, "%s fill span %s" % [piece, span])


func test_signs_overshoot_by_exactly_the_token() -> void:
	var overshoot: float = UiTokens.motion(&"swing_overshoot")
	var peak: float = 0.0
	for i: int in 1001:
		peak = maxf(peak, UiMotion.back_out(i / 1000.0, overshoot))
	assert_almost_eq(peak - 1.0, overshoot, 0.002)
	assert_almost_eq(UiMotion.back_out(1.0, overshoot), 1.0, 0.0001)
