// The sky of a dream, on the inner walls of its cube (after the artist's shader of map set v20). First the sky of the game
// itself (sky_a; under the bridge plain blackness), so the sleeper does not know they sleep. Then dream 0 -> 1: it is torn
// in strips and gives way pixel by pixel to the sky of the nightmare (sky_b). And noise 0 -> 1: red noise eats that one,
// driven by what happens (Dream.shock). The pictures are laid out as in sky_psx.gdshaderinc.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;

#include "res://assets/shaders/sky_psx.gdshaderinc"

// There is no plain sky, only blackness.
uniform bool void_first = false;
uniform float dream : hint_range(0.0, 1.0) = 0.0;
uniform float noise : hint_range(0.0, 1.0) = 0.0;
// How hard the sleeper is being woken: the noise runs faster.
uniform float pressure : hint_range(0.0, 1.0) = 0.0;
uniform vec3 tint = vec3(0.55, 0.012, 0.015);
uniform float red_amount : hint_range(0.0, 1.0) = 0.75;
uniform float brightness : hint_range(0.0, 2.0) = 0.32;
uniform float pixel = 5.0;
uniform float fps = 10.0;

varying vec3 local_pos;
varying vec3 local_cam;

float hash(vec2 p) {
	// Without a sine: that one makes stripes of big numbers.
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float hash3(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float vnoise(vec3 x) {
	vec3 i = floor(x), f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float seep_noise(vec3 p) {
	float s = 0.0, a = 0.5;
	for (int i = 0; i < 4; i++) { s += a * vnoise(p); p = p * 2.03 + 7.1; a *= 0.5; }
	return s;
}

void vertex() {
	local_pos = VERTEX;
	local_cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	float rate = fps + pressure * 36.0;
	float t = mod(floor(TIME * rate), 997.0);
	vec2 p = floor(FRAGCOORD.xy / pixel);
	float row = floor(FRAGCOORD.y / (pixel * 5.0));
	vec3 d = normalize(local_pos - local_cam);
	// Rows of the picture are torn sideways: most in the middle of the change, and as the noise comes.
	float g = clamp(4.0 * dream * (1.0 - dream) + 0.7 * smoothstep(0.03, 0.5, noise), 0.0, 1.0);
	float rip = step(1.0 - 0.22 * g, hash(vec2(row, t * 0.37))) * (hash(vec2(t, row)) - 0.5) * 0.35 * g;
	float ca = cos(rip), sa = sin(rip);
	d.xz = mat2(vec2(ca, sa), vec2(-sa, ca)) * d.xz;
	float seep = seep_noise(d * 2.6 + vec3(0.0, TIME * 0.03, 0.0));
	// Strictly inside 0..1: or dots of the old sky are left at the end.
	float dith = 0.002 + 0.997 * hash(p * 1.7 + vec2(t * 3.1, 9.0));
	// The plain sky, the sky of the dream.
	float wd = dream >= 0.999 ? 1.0 : smoothstep(0.0, 0.55, dream * 1.45 - seep) * step(0.001, dream);
	float take = wd > 0.002 ? step(dith, wd) : 0.0;
	vec3 c = vec3(0.0);
	if (take > 0.5 || !void_first) { c = to_lin(sky_paint_k(to_sky(d), 1.0, TIME, take)); }
	// It all reddens before the noise.
	c = mix(c, vec3(dot(c, vec3(0.3, 0.6, 0.1))) * vec3(2.4, 0.25, 0.2), 0.55 * smoothstep(0.05, 0.7, noise));
	// The red noise.
	float n = hash(p + vec2(t * 17.13, t * 31.71));
	float tear = step(0.985 - pressure * 0.25, hash(vec2(row, t)));
	n = mix(n, hash(vec2(p.x + t * 91.0, row)), tear);
	float fl = step(0.996 - pressure * 0.04, hash(vec2(t, 7.0))) * pressure;
	n = n * n;
	vec3 s = vec3(n) * (brightness + pressure * 0.35);
	s = mix(s, s * tint * 3.0, clamp(red_amount + pressure * 0.5, 0.0, 1.0));
	s += vec3(fl);
	float w = noise >= 0.999 ? 1.0 : smoothstep(0.0, 0.55, noise * 1.45 - seep_noise(d * 3.1 - vec3(0.0, TIME * 0.05, 4.0))) * step(0.001, noise);
	w = max(w, flash);
	float mask = w > 0.002 ? step(0.002 + 0.997 * hash(p * 1.3 + vec2(t * 2.3, 5.0)), w) : 0.0;
	ALBEDO = mix(c, s * mix(0.35, 1.0, w), mask);
}
