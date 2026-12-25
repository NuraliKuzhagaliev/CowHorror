shader_type spatial;
// The low mist that lies on the ground of the steppe; RoadFog says how thick it is.
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled, fog_disabled;

uniform vec3 mist_color : source_color = vec3(0.02, 0.025, 0.033);
uniform float strength = 0.0;       // 0..1
uniform float near_m = 3.5;
uniform float far_m = 13.0;
uniform float fog_end = 60.0;
varying vec3 wpos;

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float d = distance(wpos, CAMERA_POSITION_WORLD);
	vec2 p = floor(wpos.xz * 6.0) / 6.0;
	float n = vn(p * 0.23 + vec2(TIME * 0.11, TIME * 0.05)) * 0.6 + vn(p * 0.71 - vec2(TIME * 0.17, 0.0)) * 0.4;
	float a = smoothstep(near_m, far_m, d) * strength * (0.45 + 0.75 * n) * COLOR.a;
	a = floor(clamp(a, 0.0, 0.97) * 12.0 + 0.5) / 12.0;
	ALBEDO = mist_color;
	ALPHA = a;
}
