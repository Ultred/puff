shader_type canvas_item;
// Grades a piece toward the world: less saturation and value, so it doesn't outshine Puff.

uniform float saturation = 1.0;
uniform float value = 1.0;

void fragment() {
	float luma = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
	COLOR.rgb = mix(vec3(luma), COLOR.rgb, saturation) * value;
}
