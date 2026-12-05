shader_type canvas_item;
// Fills a word's letters with a rainbow that slides along it: the label is drawn with a white font, so its fill is the
// bright part and the dark ink outline and shadow are left as they are. Each letter has its own offset, so the gradient
// runs on from the letter before it.

uniform vec4 stops[7] : source_color;
uniform int count = 7;
uniform float offset = 0.0;
uniform float freq = 0.004;
varying vec2 local;

void vertex() {
	local = VERTEX;
}

vec3 rainbow(float t) {
	float at = fract(t) * float(count);
	int i = int(floor(at));
	float k = smoothstep(0.0, 1.0, at - float(i));
	return mix(stops[i % count].rgb, stops[(i + 1) % count].rgb, k);
}

void fragment() {
	float luma = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
	float fill = smoothstep(0.55, 0.85, luma);
	vec3 paint = rainbow(offset + local.x * freq - local.y * freq * 0.5);
	COLOR.rgb = mix(COLOR.rgb, paint, fill);
}
