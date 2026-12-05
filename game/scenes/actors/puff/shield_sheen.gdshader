// The shield bubble's living sheen: bands of a small hue turn and alpha shimmer drift round the bubble, on the pale
// sheen only; the darker brown rim keeps its painted colour. `clock` comes from the rig's step, so a pause freezes it.
shader_type canvas_item;

uniform float clock = 0.0;
uniform float hue_deg = 20.0;
uniform float alpha_amount = 0.2;
uniform float hz = 0.3;
uniform float bands = 3.0;
uniform float rim_luma = 0.5;

vec3 hue_turn(vec3 c, float angle) {
	// A turn about the grey axis keeps the brightness of the pastel paint.
	vec3 k = vec3(0.57735);
	float s = sin(angle);
	float co = cos(angle);
	return c * co + cross(k, c) * s + k * dot(k, c) * (1.0 - co);
}

void fragment() {
	vec4 c = COLOR;
	float luma = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	float sheen = smoothstep(rim_luma, rim_luma + 0.15, luma);
	vec2 p = UV - vec2(0.5);
	float wave = sin(atan(p.y, p.x) * bands + clock * TAU * hz);
	c.rgb = mix(c.rgb, hue_turn(c.rgb, radians(hue_deg) * wave), sheen);
	c.a *= 1.0 + alpha_amount * wave * sheen;
	COLOR = c;
}
