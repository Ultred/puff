// Low-air edges: a band of `tint` with alpha along all four screen edges, the same width in pixels on every side at any
// aspect ratio (distances are in screen heights), softest toward the middle and rounded at the corners. It covers the
// whole screen, the top included (the HUD is drawn over it), and is centred on the screen.
shader_type canvas_item;

uniform float strength : hint_range(0.0, 1.0) = 0.4;
uniform float aspect = 1.7778;
uniform float band = 0.34;
uniform vec3 tint = vec3(0.04, 0.12, 0.23);

void fragment() {
	vec2 q = vec2(min(UV.x, 1.0 - UV.x) * aspect, min(UV.y, 1.0 - UV.y));
	// A soft minimum of the two edge distances, so the corners round off instead of creasing.
	float e = -log(exp(-12.0 * q.x) + exp(-12.0 * q.y)) / 12.0;
	COLOR = vec4(tint, (1.0 - smoothstep(0.0, band, e)) * strength);
}
