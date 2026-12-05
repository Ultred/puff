shader_type canvas_item;
// Shows a meter's fill by amount on the kit's own bar art: past the fill line the fill (the bar's blue water, or the
// whole bar when key_water is off) is tinted to the empty colour; the alarm and hit flash tint the shown water. A
// lighter ghost chunk shows between the fill line and ghost (the lost amount draining away), the fill's edge can glow,
// and the edge is a soft, rounded meniscus that wobbles (slosh), leans while the level moves (tilt), carries a bright
// foam line and, over a dark tube (hide_empty), leaves a faint wet sheen with drip streaks just behind it. Tints, never
// redraws.

uniform vec2 span = vec2(0.0, 1.0);
uniform float amount : hint_range(0.0, 1.0) = 1.0;
uniform float ghost : hint_range(0.0, 1.0) = 0.0;
uniform float ghost_lighten : hint_range(0.0, 1.0) = 0.5;
uniform bool key_water = true;
// A fill drawn over a dark tube hides its empty part instead of tinting it.
uniform bool hide_empty = false;
uniform vec4 empty_tint : source_color = vec4(0.16, 0.23, 0.29, 1.0);
uniform vec4 pale_tint : source_color = vec4(0.81, 0.96, 1.0, 1.0);
uniform float warn : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float glow : hint_range(0.0, 1.0) = 0.0;
uniform float glow_width = 0.025;
uniform float lift : hint_range(0.0, 1.0) = 0.0;
uniform float slosh = 0.0;
uniform float slosh_speed = 2.6;
uniform float clock = 0.0;
uniform float curve = 0.0;
uniform float soft = 0.004;
uniform float tilt = 0.0;
uniform float foam = 0.0;
uniform float foam_w = 0.012;
uniform float trail = 0.0;
uniform float trail_w = 0.05;
uniform float trail_alpha = 0.4;
uniform float tremble = 0.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	// The cutter's water key (measure.water): blue well over red is water; the ticks and the outline are not.
	float m = key_water ? clamp((c.b - c.r - 0.157) / 0.157, 0.0, 1.0) : 1.0;
	float height = UV.y * 2.0 - 1.0;
	float wobble = slosh * (sin(UV.y * 38.0 + clock * slosh_speed) + 0.5 * sin(UV.y * 71.0 - clock * slosh_speed * 1.6))
			+ tremble * sin(UV.y * 90.0 + clock * 23.0);
	// A rounded front (the middle leads), leaning with the level's motion, wobbling on top.
	float shape = wobble + curve * (1.0 - height * height) + tilt * height;
	float line = mix(span.x, span.y, amount) + shape;
	float ghost_line = mix(span.x, span.y, max(ghost, amount)) + shape;
	float edge = max(fwidth(UV.x), 0.0001) + soft;
	float past = smoothstep(line - edge, line + edge, UV.x);
	float past_ghost = smoothstep(ghost_line - edge, ghost_line + edge, UV.x);
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	// Low air and hits brighten the water toward a pale white-cyan; nothing here goes red.
	vec3 shown = mix(c.rgb, pale_tint.rgb * (0.7 + 0.5 * lum), clamp(max(warn, flash), 0.0, 1.0) * m);
	float near = exp(-pow((UV.x - line) / glow_width, 2.0)) * (1.0 - past);
	shown += vec3(0.55, 0.7, 0.8) * glow * near * m;
	float foam_band = exp(-pow((UV.x - line + foam_w * 0.6) / foam_w, 2.0)) * (1.0 - past);
	shown = mix(shown, vec3(0.92, 0.98, 1.0), clamp(foam * foam_band * (0.65 + 0.35 * sin(UV.y * 55.0 + clock * 3.0)), 0.0, 1.0) * m);
	shown = shown * (1.0 + 0.3 * lift) + vec3(0.22, 0.16, 0.02) * lift * lum * m;
	vec3 chunk = mix(c.rgb, vec3(1.0), ghost_lighten);
	vec3 drained = empty_tint.rgb * (0.6 + 0.8 * lum);
	vec3 col = mix(shown, chunk, (past - past_ghost) * m);
	col = mix(col, drained, past_ghost * m);
	// COLOR already holds the texture times the vertex colour, so only its rgb is replaced and its alpha trimmed.
	float keep = 1.0 - (hide_empty ? past_ghost * m : 0.0);
	// The wet trail: pale streaks (a hash of the row) that thin out with the distance behind the edge.
	float streak = step(0.55, fract(sin(floor(UV.y * 16.0) * 91.7) * 437.5));
	float sheen = trail * exp(-max(UV.x - ghost_line, 0.0) / trail_w) * (0.3 + 0.7 * streak) * (1.0 - keep);
	COLOR.rgb = mix(col, vec3(0.72, 0.92, 1.0), clamp(sheen, 0.0, 1.0));
	COLOR.a *= max(keep, sheen * trail_alpha);
}
