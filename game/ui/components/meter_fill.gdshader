shader_type canvas_item;
// Shows a meter's fill by amount on the kit's own bar art: past the fill line the fill (the bar's blue water, or the
// whole bar when key_water is off) is tinted to the empty colour; the alarm tints the shown water. Tints, never redraws.

uniform vec2 span = vec2(0.0, 1.0);
uniform float amount : hint_range(0.0, 1.0) = 1.0;
uniform bool key_water = true;
uniform vec4 empty_tint : source_color = vec4(0.16, 0.23, 0.29, 1.0);
uniform vec4 warn_tint : source_color = vec4(0.91, 0.25, 0.16, 1.0);
uniform float warn : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	// The cutter's water key (measure.water): blue well over red is water; the ticks and the outline are not.
	float m = key_water ? clamp((c.b - c.r - 0.157) / 0.157, 0.0, 1.0) : 1.0;
	float line = mix(span.x, span.y, amount);
	float edge = max(fwidth(UV.x), 0.0001);
	float empty = smoothstep(line - edge, line + edge, UV.x) * m;
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 shown = mix(c.rgb, warn_tint.rgb * (0.45 + 0.75 * lum), warn * m);
	vec3 drained = empty_tint.rgb * (0.6 + 0.8 * lum);
	COLOR *= vec4(mix(shown, drained, empty), c.a);
}
