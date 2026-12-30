// The flame in a barrel (after the artist's shader of map set v25): an upright card that turns to the camera. Big pixels, five
// colours, twelve pictures a second, no halo. It can lean: under the bridge the sleeper finds the way by it.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

uniform float power : hint_range(0.0, 1.0) = 1.0;
// Where it leans to in the world; its length (0 to about 1.2) is how far.
uniform vec3 lean_to = vec3(0.0);
uniform float seed = 0.0;
const vec2 PIXELS = vec2(38.0, 22.0);
// Width to height of the card: room for the lean.
const float ASPECT = 1.75;
varying flat float lean;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

float noise(vec2 x) {
	vec2 i = floor(x), f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	vec3 up = vec3(0.0, 1.0, 0.0), at = MODEL_MATRIX[3].xyz;
	vec3 z = normalize(vec3(CAMERA_POSITION_WORLD.x - at.x, 0.0001, CAMERA_POSITION_WORLD.z - at.z));
	vec3 x = normalize(cross(up, z));
	lean = dot(lean_to, x);
	// What leans towards one or away lies down over the rim: lower, and nearer or farther with its tip.
	float deep = dot(lean_to, z);
	float wide = length(MODEL_MATRIX[0].xyz), high = length(MODEL_MATRIX[1].xyz) * (1.0 - 0.28 * length(lean_to) - 0.2 * abs(deep));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(x * wide, 0.0), vec4(up * high + z * deep * 0.8, 0.0), vec4(z * wide, 0.0), vec4(at, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec2 uv = (floor(UV * PIXELS) + 0.5) / PIXELS;
	float y = 1.0 - uv.y, t = floor(TIME * 12.0) / 12.0 + seed;
	float x = (uv.x - 0.5) * ASPECT - lean * y * (0.45 + 0.55 * y) * 0.95;
	// Three tongues on one foot, their tops torn.
	float d = -1.0;
	for (int i = 0; i < 3; i++) {
		float n = float(i), middle = (n - 1.0) * 0.17 + (noise(vec2(t * 2.3 + n * 9.0, y * 3.0 - t * 4.0)) - 0.5) * 0.26 * y;
		float k = y / max(power * (0.52 + 0.44 * noise(vec2(t * 3.7 + n * 17.0, n))), 0.01);
		float w = 0.19 * pow(max(1.0 - k, 0.0), 0.7) * (0.75 + 0.5 * smoothstep(0.0, 0.2, k));
		d = max(d, k < 1.0 ? 1.0 - abs(x - middle) / max(w, 0.001) : -1.0);
	}
	d += (noise(vec2(uv.x * 11.0, y * 7.0 - t * 6.5)) - 0.55) * 0.75 * smoothstep(0.15, 0.7, y);
	// Shreds that have torn off.
	float shred = step(0.955, hash(vec2(floor(uv.x * 19.0 * ASPECT - lean * y * 16.0), floor(y * 15.0 - t * 9.0)) + seed)) * step(0.45, y) * step(abs(x), 0.2) * step(y, 0.98 * power);
	vec3 c = vec3(0.42, 0.05, 0.02);
	c = mix(c, vec3(0.86, 0.17, 0.03), step(0.16, d));
	c = mix(c, vec3(1.0, 0.44, 0.06), step(0.34, d));
	c = mix(c, vec3(1.0, 0.78, 0.26), step(0.56, d));
	c = mix(c, vec3(1.0, 0.96, 0.74), step(0.78, d) * step(y, 0.42));
	c = mix(c, vec3(0.9, 0.3, 0.05), shred * step(d, 0.04));
	ALBEDO = c;
	ALPHA = max(step(0.04, d), shred) * step(0.01, power);
}
