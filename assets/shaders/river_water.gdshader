shader_type spatial;
// The river: two sliding layers of the water texture, each patch with its own offset so that no pattern repeats. Farther off
// it mirrors the sky of SkyRig instead: pink ripples at dusk, the path of the moon at night. RiverWater puts it on.
render_mode cull_disabled;

#include "res://assets/shaders/sky_psx.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec2 flow_dir = vec2(1.0, 0.0);
uniform float flow_speed = 0.45;
uniform float tile = 6.0;
uniform float ripple_amp = 0.035;
uniform float ripple_len = 6.0;
uniform float slope : hint_range(0.0, 0.3) = 0.085;
uniform float mirror : hint_range(0.0, 1.5) = 0.75;
uniform float moon_path : hint_range(0.0, 3.0) = 1.0;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);

varying vec3 wpos;

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w = sin(wpos.x / ripple_len * 6.2832 + TIME * 1.3) * cos(wpos.z / (ripple_len * 1.4) * 6.2832 - TIME * 0.9);
	VERTEX.y += w * ripple_amp;
}

void fragment() {
	vec3 to = wpos - CAMERA_POSITION_WORLD;
	float dist = length(to);
	to /= max(dist, 0.001);
	vec2 d = normalize(flow_dir), side = vec2(-d.y, d.x);
	float cell = tile / 128.0 * exp2(floor(max(log2(max(dist, 1.0) / 7.0), 0.0)));
	vec2 p = (floor(wpos.xz / cell) + 0.5) * cell;
	float t = floor(TIME * 12.0) / 12.0;

	float k = vn(wpos.xz * 0.055 + 3.1) * 9.0;
	float pick = floor(k) + step(h21(p * 7.31), smoothstep(0.25, 0.75, fract(k)));
	vec2 off = vec2(h21(vec2(pick, 1.7)), h21(vec2(pick, 8.3)));
	vec2 uv = wpos.xz / tile + off + d * TIME * flow_speed / tile + side * sin(TIME * 0.21 + pick) * 0.03;
	vec3 c = texture(albedo_tex, uv).rgb;
	vec3 avg = textureLod(albedo_tex, uv, 7.0).rgb;
	c = mix(avg, c, 0.9 * exp(-dist / 26.0)) * tint.rgb;

	vec2 q = vec2(dot(p, d), dot(p, side));
	vec2 a1 = q * vec2(0.55, 1.05) + vec2(t * flow_speed * 1.4, t * 0.25), a2 = q * vec2(1.9, 3.1) + vec2(t * flow_speed * 2.6, -t * 0.4);
	vec2 s = vec2(vn(a1) + 0.6 * vn(a2) - 0.8, vn(a1 + 41.3) + 0.6 * vn(a2 + 17.9) - 0.8) * slope * 1.6;
	s += (vec2(h21(p + t), h21(p.yx - t)) - 0.5) * slope * 0.16;
	vec3 n = normalize(vec3(s.x * d.x + s.y * side.x, 1.0, s.x * d.y + s.y * side.y));
	vec3 r = reflect(to, n);
	r.y = abs(r.y) + 0.015;
	vec3 sk = sky_paint(to_sky(r), 0.0, TIME);
	float fr = pow(1.0 - clamp(dot(-to, n), 0.0, 1.0), 3.2);
	float bright = max(dot(sk, vec3(0.33)) - 0.62, 0.0);
	vec3 refl = to_lin(sk) * (0.05 + 0.95 * fr) * mirror + vec3(0.80, 0.82, 1.0) * bright * moon_path * (0.35 + fr);

	ALBEDO = c * (1.0 - 0.7 * fr * min(mirror, 1.0));
	EMISSION = refl;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.4;
}

void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
	if (!LIGHT_IS_DIRECTIONAL) {
		float g = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 70.0);
		SPECULAR_LIGHT += floor(g * 6.0 + 0.5) / 6.0 * ATTENUATION * LIGHT_COLOR * 0.22;
	}
}
