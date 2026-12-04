shader_type canvas_item;
// Pushes the drawing sideways in a smooth bump around one row: a net bowing where Puff meets it. All in texture px;
// the sprite's region is widened by `margin` on each side so the pushed mesh has room, and what falls off the
// texture there is clear.

uniform float push = 0.0;
uniform float centre = 0.0;
uniform float reach_up = 1.0;
uniform float reach_down = 1.0;

varying float row;
varying vec4 tint;

void vertex() {
	row = VERTEX.y;
	tint = COLOR;
}

void fragment() {
	float d = row - centre;
	float reach = max(d < 0.0 ? reach_up : reach_down, 0.001);
	float bump = 1.0 - smoothstep(0.0, 1.0, abs(d) / reach);
	vec2 uv = UV - vec2(push * bump / float(textureSize(TEXTURE, 0).x), 0.0);
	vec4 paint = texture(TEXTURE, uv);
	if (uv.x < 0.0 || uv.x > 1.0) {
		paint = vec4(0.0);
	}
	COLOR = paint * tint;
}
