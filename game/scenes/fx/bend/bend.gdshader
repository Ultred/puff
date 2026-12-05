// Bends one painted pose on a grid mesh. VERTEX is in the pose's own pixels with the pivot (ball centre) at 0; the
// weight map (r tail, g fins, b cheek and belly, a free = not rigid) is read per vertex at the rest UV.
// All amounts at 0 = the exact pose. BendMirror (bend_mirror.gd) repeats this maths on the CPU for the pop test.
shader_type canvas_item;

const int FINS = 3;

uniform sampler2D weights : filter_linear, repeat_disable;
uniform vec2 tail_root;
uniform float tail_angle;
uniform vec2 fin_root[FINS];
uniform float fin_angle[FINS];
uniform float cheek_swell;
uniform float wave_amp;
uniform float wave_phase;
uniform float wave_len = 320.0;
uniform float wave_head_x;
uniform float wave_tail_x;
uniform vec2 body_scale = vec2(1.0);

// The body wave's height at x: none ahead of the head, full at the tail end.
float wave_at(float x) {
	float back = clamp((x - wave_head_x) / (wave_tail_x - wave_head_x), 0.0, 1.0);
	back = back * back * (3.0 - 2.0 * back);
	return wave_amp * back * sin(x / wave_len * TAU - wave_phase);
}

vec2 turn(vec2 p, vec2 centre, float angle) {
	vec2 d = p - centre;
	float s = sin(angle);
	float c = cos(angle);
	return centre + vec2(c * d.x - s * d.y, s * d.x + c * d.y);
}

void vertex() {
	vec4 w = textureLod(weights, UV, 0.0);
	float free = w.a;
	vec2 rest = VERTEX;
	vec2 p = rest;
	// Each fin turns about its own root; a vertex belongs to the nearest root, so one channel holds every fin.
	int near = 0;
	float best = 1e9;
	for (int i = 0; i < FINS; i++) {
		float d = distance(rest, fin_root[i]);
		if (d < best) {
			best = d;
			near = i;
		}
	}
	// A fin and the tail are solid pieces: each turns whole about its hinge, and the swell and the body wave move
	// them as they move their hinge, so no wave or swell ever shears across them.
	p = turn(p, fin_root[near], fin_angle[near] * w.g * free);
	p = turn(p, tail_root, tail_angle * w.r * free);
	float piece = max(w.g, w.r);
	p += p * cheek_swell * w.b * free * (1.0 - piece);
	float wave = mix(mix(wave_at(rest.x), wave_at(fin_root[near].x), w.g), wave_at(tail_root.x), w.r);
	p.y += wave * free;
	VERTEX = p * body_scale;
}
