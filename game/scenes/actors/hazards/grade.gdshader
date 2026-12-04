shader_type canvas_item;
// Grades a piece toward the world: less saturation and value, optionally a touch of the water's colour (tint, tint_amount)
// and a soft fade over the piece's foot (foot_from .. foot_to as a share of its height, down to foot_alpha) so it sinks
// into the sand. The defaults leave a piece as drawn.

uniform float saturation = 1.0;
uniform float value = 1.0;
uniform vec3 tint : source_color = vec3(0.2, 0.42, 0.47);
uniform float tint_amount = 0.0;
uniform float foot_from = 2.0;
uniform float foot_to = 3.0;
uniform float foot_alpha = 0.0;

void fragment() {
	float luma = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
	COLOR.rgb = mix(vec3(luma), COLOR.rgb, saturation) * value;
	COLOR.rgb = mix(COLOR.rgb, tint, tint_amount);
	COLOR.a *= mix(1.0, foot_alpha, smoothstep(foot_from, foot_to, UV.y));
}
