shader_type canvas_item;
// One half of a shield drawing, split softly across the bubble's middle: the front half, or with `back` the other
// half, fainter. `axis` and `bias` turn the drawing's own position into the signed distance toward the front, in
// bubble radii; `fwd_axis` and `fwd_bias` the same toward Puff's way ahead. With `rush` (the speed look, 0..1) the
// leading rim is brighter and crisper, the trailing rim softer and fainter, and a glint slides along the rim.

uniform vec2 axis = vec2(0.0, -1.0);
uniform float bias = 0.0;
uniform float soft = 0.35;
uniform float back = 0.0;
uniform float back_alpha = 0.6;
uniform vec2 fwd_axis = vec2(1.0, 0.0);
uniform float fwd_bias = 0.0;
uniform float rush = 0.0;
// 0 .. 1 along its slide from the nose toward the tail.
uniform float glint = 0.0;
uniform float lead_bright = 0.3;
uniform float lead_sat = 0.2;
// White lifted into the leading rim, so its dark ink and pale tube both read brighter.
uniform float lead_lift = 0.2;
uniform float lead_crisp = 0.4;
uniform vec2 lead_cos = vec2(0.15, 0.75);
uniform float rim_from = 0.72;
uniform float trail_fade = 0.3;
uniform float trail_soft_px = 5.0;
uniform vec2 trail_cos = vec2(0.1, 0.7);
uniform float glint_bright = 0.4;
uniform float glint_width = 0.35;
uniform float glint_reach = 0.8;

varying float side;
varying float ahead;
varying vec4 tint;

void vertex() {
	side = dot(VERTEX, axis) + bias;
	ahead = dot(VERTEX, fwd_axis) + fwd_bias;
	tint = COLOR;
}

void fragment() {
	if (rush > 0.001) {
		vec2 p = vec2(ahead, side);
		float r = max(length(p), 0.0001);
		float lean = ahead / r;
		float rim = smoothstep(rim_from, rim_from + 0.2, r);
		float trail = smoothstep(trail_cos.x, trail_cos.y, -lean) * rush;
		// The trailing side: a small blur of its own paint, a little fainter.
		vec2 d = TEXTURE_PIXEL_SIZE * trail_soft_px;
		vec4 blur = (texture(TEXTURE, UV + vec2(d.x, 0.0)) + texture(TEXTURE, UV - vec2(d.x, 0.0))
			+ texture(TEXTURE, UV + vec2(0.0, d.y)) + texture(TEXTURE, UV - vec2(0.0, d.y))) * 0.25 * tint;
		COLOR = mix(COLOR, blur, trail);
		COLOR.a *= 1.0 - trail_fade * trail;
		float lead = smoothstep(lead_cos.x, lead_cos.y, lean) * rim * rush;
		float grey = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
		vec3 rgb = mix(vec3(grey), COLOR.rgb, 1.0 + lead_sat * lead);
		float g = acos(clamp(lean, -1.0, 1.0)) / 3.14159 - glint * glint_reach;
		float shine = exp(-g * g / (glint_width * glint_width * 0.1)) * (1.0 - glint) * rim * rush;
		COLOR.rgb = rgb * (1.0 + lead_bright * lead) + vec3(lead_lift * lead + glint_bright * shine);
		COLOR.a = mix(COLOR.a, smoothstep(0.03, 0.55, COLOR.a), lead_crisp * lead);
	}
	float front = smoothstep(-soft, soft, side);
	COLOR.a *= mix(front, (1.0 - front) * back_alpha, back);
}
