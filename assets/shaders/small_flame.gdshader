// A small live flame (his lantern): a 1x1 plane with the wick at the middle of its lower edge. Big pixels, stepped colours, no blur.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

uniform float power : hint_range(0.0, 1.0) = 1.0; // height and brightness
uniform float lean = 0.0; // bent by wind and running, -1..1
uniform vec2 cells = vec2(14.0, 22.0);
uniform float hot = 1.12;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float value_noise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	// Always faces the viewer but stands upright, whatever the hand does.
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 z = normalize(vec3(CAMERA_POSITION_WORLD.x - at.x, 0.0001, CAMERA_POSITION_WORLD.z - at.z));
	vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), z));
	float wide = length(MODEL_MATRIX[0].xyz);
	float high = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(x * wide, 0.0), vec4(0.0, high, 0.0, 0.0), vec4(z * wide, 0.0), vec4(at, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec2 uv = (floor(UV * cells) + 0.5) / cells;
	float y = 1.0 - uv.y;
	float t = floor(TIME * 16.0) / 16.0;
	float k = y / mix(0.18, 1.0, power);
	float x = uv.x - 0.5 - lean * y * y * 0.9 - (value_noise(vec2(y * 5.0 - t * 5.5, t * 1.7)) - 0.5) * 0.30 * k;
	float w = 0.20 * pow(max(1.0 - k, 0.0), 0.62) * (0.45 + 1.35 * smoothstep(0.0, 0.22, k)) * mix(0.7, 1.0, power);
	float d = 1.0 - abs(x) / max(w, 0.001);
	d += (value_noise(vec2(uv.x * 9.0, k * 5.0 - t * 7.0)) - 0.6) * 0.55 * k;
	d = k < 1.0 ? d : 0.0;
	vec3 c = vec3(0.0);
	c = mix(c, vec3(1.0, 0.22, 0.03), step(0.02, d));
	c = mix(c, vec3(1.0, 0.50, 0.08), step(0.24, d));
	c = mix(c, vec3(1.0, 0.82, 0.36), step(0.50, d));
	c = mix(c, vec3(1.0, 0.95, 0.72), step(0.74, d) * step(k, 0.55));
	c = mix(c, vec3(0.10, 0.22, 0.95), step(0.02, d) * step(k, 0.13));
	ALBEDO = c * hot * mix(0.6, 1.0, power);
	ALPHA = step(0.02, d) * step(0.004, power) * mix(0.96, 0.75, k);
}
