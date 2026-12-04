extends GutTest


func test_every_theme_colour_is_a_valid_html_colour() -> void:
	for name: String in UiTokens.data().table("theme.colors"):
		assert_true(Color.html_is_valid(UiTokens.text("colors." + name)), "theme colour %s is not a colour" % name)


func test_every_sliced_piece_is_built_and_its_margins_fit() -> void:
	# Bars are pills that only stretch sideways, so their margins may take the whole height.
	for piece: String in UiTokens.data().table("theme.art.nine"):
		var path: String = UiTokens.text("art.dir") + piece + ".png"
		assert_true(ResourceLoader.exists(path), "%s missing: run tools/raster_ui.gd" % path)
		var size: Vector2 = UiArt.texture(piece).get_size()
		var m: Vector4 = UiArt.nine(piece)
		assert_lt(m.x + m.z, size.x, "%s margins wider than the piece" % piece)
		assert_lte(m.y + m.w, size.y, "%s margins taller than the piece" % piece)


func test_signs_overshoot_by_exactly_the_token() -> void:
	var overshoot: float = UiTokens.motion(&"swing_overshoot")
	var peak: float = 0.0
	for i: int in 1001:
		peak = maxf(peak, UiMotion.back_out(i / 1000.0, overshoot))
	assert_almost_eq(peak - 1.0, overshoot, 0.002)
	assert_almost_eq(UiMotion.back_out(1.0, overshoot), 1.0, 0.0001)
