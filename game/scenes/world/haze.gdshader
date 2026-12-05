// Water haze for every background piece (docs/research/depth-and-atmosphere.md, finding 2): pushes the painted colour
// toward a vertical blue-green gradient, flattens contrast and drops red first, by the layer's depth. Reads only the
// piece's own texture (no screen copy); lod blurs it through its own mipmaps. saturation and contrast calm the
// painting and value scales its brightness (1 = as painted). strength 0 = the exact painting.
shader_type canvas_item;

uniform vec3 top_color = vec3(0.42, 0.86, 0.9);
uniform vec3 bottom_color = vec3(0.07, 0.5, 0.66);
uniform float haze : hint_range(0.0, 1.0) = 0.0;
uniform float flatten : hint_range(0.0, 1.0) = 0.0;
uniform float red_loss : hint_range(0.0, 1.0) = 0.0;
uniform float darken : hint_range(0.0, 1.0) = 0.0;
uniform float saturation : hint_range(0.0, 1.0) = 1.0;
uniform float contrast : hint_range(0.0, 1.0) = 1.0;
uniform float contrast_mid : hint_range(0.0, 1.0) = 0.45;
uniform float value : hint_range(0.0, 1.5) = 1.0;
uniform vec3 cool = vec3(1.0);
uniform float lod = 0.0;
uniform float strength = 1.0;
// Speed smear: texels of the painting trailed along x (the far world at speed; 0 = the exact painting).
uniform float smear = 0.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

vec4 paint_at(sampler2D tex, vec2 uv) {
	return lod > 0.0 ? textureLod(tex, uv, lod) : texture(tex, uv);
}

void fragment() {
	vec4 paint = paint_at(TEXTURE, UV);
	if (smear > 0.0) {
		vec4 sum = vec4(paint.rgb * paint.a, paint.a);
		float weights = 1.0;
		for (int i = 1; i <= 6; i++) {
			float k = float(i) / 6.0;
			float w = 1.0 - 0.6 * k;
			vec4 s = paint_at(TEXTURE, UV + vec2(smear * k * TEXTURE_PIXEL_SIZE.x, 0.0));
			sum += vec4(s.rgb * s.a, s.a) * w;
			weights += w;
		}
		paint = vec4(sum.rgb / max(sum.a, 0.0001), sum.a / weights);
	}
	vec3 c = paint.rgb;
	vec3 water = mix(top_color, bottom_color, clamp(SCREEN_UV.y, 0.0, 1.0));
	float h = haze * strength;
	float grey = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(grey), c, mix(1.0, saturation, strength));
	c = mix(vec3(contrast_mid), c, mix(1.0, contrast, strength));
	grey = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(mix(grey, 0.5, 0.35)), flatten * strength);
	c.r *= 1.0 - red_loss * strength * 0.6;
	c = mix(c, water, h);
	c = mix(c, c * cool, darken);
	c *= 1.0 - darken * 0.55;
	c *= mix(1.0, value, strength);
	COLOR = vec4(c, paint.a) * tint;
}
