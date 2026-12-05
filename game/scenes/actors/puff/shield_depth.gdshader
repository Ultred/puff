shader_type canvas_item;
// One half of a shield drawing, split softly across the bubble's middle: the front half, or with `back` the other
// half, fainter. `axis` and `bias` turn the drawing's own position into the signed distance toward the front, in
// bubble radii.

uniform vec2 axis = vec2(0.0, -1.0);
uniform float bias = 0.0;
uniform float soft = 0.35;
uniform float back = 0.0;
uniform float back_alpha = 0.6;

varying float side;

void vertex() {
	side = dot(VERTEX, axis) + bias;
}

void fragment() {
	float front = smoothstep(-soft, soft, side);
	COLOR.a *= mix(front, (1.0 - front) * back_alpha, back);
}
