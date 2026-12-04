// Soft darker corners over the whole field, drawn as black (or `tint`, the low-O2 alarm) with alpha (no screen read).
// The top hud_px stay clear so the HUD strip is never darkened.
shader_type canvas_item;

uniform float strength : hint_range(0.0, 1.0) = 0.32;
uniform float inner = 0.55;
uniform float outer = 1.05;
uniform float hud_share = 0.11;
uniform vec3 tint = vec3(0.0);

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, 2.0);
	float d = length(p * vec2(1.0, 0.75));
	float shade = smoothstep(inner, outer, d) * strength;
	shade *= smoothstep(hud_share, hud_share * 2.0, UV.y);
	COLOR = vec4(tint, shade);
}
