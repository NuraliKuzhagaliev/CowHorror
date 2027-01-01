// The painted skies of map set v23 (by the map artist), shared by the sky, the river that mirrors it and the dreams.
// SkyRig sets everything. A picture is an atlas of 3 by 2 cube faces: +X -X +Y / -Y +Z -Z.
// Stars (star_tex) and the drifting night clouds (cloud_tex) are layers of their own; colours end in 15 bits, dithered.
uniform sampler2D sky_a : filter_nearest, repeat_disable, hint_default_black;
uniform sampler2D sky_b : filter_nearest, repeat_disable, hint_default_black;
uniform sampler2D star_tex : filter_nearest, repeat_disable, hint_default_black;
uniform sampler2D cloud_tex : filter_nearest, repeat_disable, hint_default_black;
uniform float blend : hint_range(0.0, 1.0) = 0.0;
uniform vec3 mix_a = vec3(0.0);
uniform vec3 mix_b = vec3(0.0);
uniform float yaw = 0.0;
uniform float face_px = 384.0;
uniform float levels = 31.0;
uniform float cloud_speed = 0.0032;
uniform float moon_el = 0.436;
uniform float storm : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
// What is left of the painted light (SkyRig.Look.tint): the pictures are far lighter than this game is.
uniform vec3 sky_tint = vec3(1.0);

float bayer4(vec2 p) {
	int x = int(p.x) & 3; int y = int(p.y) & 3;
	int v = ((x ^ y) & 1) * 8 + (y & 1) * 4 + (((x ^ y) >> 1) & 1) * 2 + ((y >> 1) & 1);
	return (float(v) + 0.5) / 16.0 - 0.5;
}

vec3 face_uv(vec3 d) {
	vec3 a = abs(d); float f; vec2 p; float m;
	if (a.x >= a.y && a.x >= a.z) { m = a.x; f = d.x > 0.0 ? 0.0 : 1.0; p = vec2(d.x > 0.0 ? -d.z : d.z, -d.y); }
	else if (a.y >= a.z) { m = a.y; f = d.y > 0.0 ? 2.0 : 3.0; p = vec2(d.x, d.y > 0.0 ? d.z : -d.z); }
	else { m = a.z; f = d.z > 0.0 ? 4.0 : 5.0; p = vec2(d.z > 0.0 ? d.x : -d.x, -d.y); }
	return vec3(p / m * 0.5 + 0.5, f);
}

vec3 face_dir(vec2 uv, float f) {
	vec2 p = uv * 2.0 - 1.0;
	if (f < 0.5) { return normalize(vec3(1.0, -p.y, -p.x)); }
	if (f < 1.5) { return normalize(vec3(-1.0, -p.y, p.x)); }
	if (f < 2.5) { return normalize(vec3(p.x, 1.0, p.y)); }
	if (f < 3.5) { return normalize(vec3(p.x, -1.0, -p.y)); }
	if (f < 4.5) { return normalize(vec3(p.x, -p.y, 1.0)); }
	return normalize(vec3(-p.x, -p.y, -1.0));
}

vec2 atlas(vec3 fu) {
	vec2 t = (floor(fu.xy * face_px) + 0.5) / face_px;
	return (t + vec2(mod(fu.z, 3.0), floor(fu.z / 3.0))) / vec2(3.0, 2.0);
}

vec3 to_lin(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c)); }

// The tones of the night clouds (of 31). The night of map set v24 is half as bright, dark even before the moon; only a
// lightning still lights them as they were (NIGHT_LIT).
const vec3 NIGHT[7] = { vec3(0.0, 0.0, 1.0), vec3(1.0, 1.0, 2.0), vec3(2.0, 2.0, 4.0), vec3(4.0, 4.0, 7.0), vec3(5.0, 6.0, 9.0), vec3(7.0, 8.0, 11.0), vec3(10.0, 11.0, 14.0) };
const vec3 NIGHT_LIT[7] = { vec3(1.0, 1.0, 3.0), vec3(2.0, 2.0, 5.0), vec3(4.0, 4.0, 8.0), vec3(6.0, 7.0, 12.0), vec3(9.0, 10.0, 16.0), vec3(14.0, 16.0, 21.0), vec3(22.0, 24.0, 28.0) };

vec3 night_clouds(vec4 cl, float ahead, float ang, float up, float crescent, float moon, float fl, vec2 px) {
	float b = bayer4(px);
	float wide = exp(-ang / 0.75) * moon;
	float near = exp(-pow(ang / 0.27, 1.25)) * moon;
	float veil = 0.27 + 0.18 * cl.b + 0.14 * wide + (0.26 + 0.22 * cl.b) * near + 0.26 * crescent * moon * (0.4 + 0.6 * cl.b) + fl * (0.45 + 0.4 * cl.b);
	float torn = 0.03 + cl.g * (0.34 + 0.20 * wide) + clamp((cl.r - ahead) * 1.4, 0.0, 1.0) * (0.12 + 0.60 * near) + 0.13 * near + 0.05 * wide + fl * (0.15 + 0.65 * cl.g);
	float t = cl.r > 0.45 + b * 0.5 ? torn : veil;
	t = mix(t, 0.35 + 0.26 * wide + 0.3 * fl, 0.85 * smoothstep(0.22, 0.02, up));
	int tone = int(clamp(floor(t * 6.0 + 0.5 + b * 0.55), 0.0, 6.0));
	return mix(NIGHT[tone], NIGHT_LIT[tone], clamp(fl * 2.0, 0.0, 1.0)) / 31.0;
}

vec3 layer(vec4 base, vec3 k, vec3 star, vec3 night) {
	vec3 c = 1.0 - (1.0 - base.rgb) * (1.0 - star * k.x * clamp((base.a - 0.25) / 0.75, 0.0, 1.0));
	return mix(c, night, k.y);
}

vec3 to_sky(vec3 d) {
	float cs = cos(yaw), sn = sin(yaw);
	return normalize(vec3(d.x * cs + d.z * sn, d.y, -d.x * sn + d.z * cs));
}

vec3 sky_paint_k(vec3 d, float star_k, float t, float bl) {
	vec3 fu = face_uv(d);
	vec2 px = floor(fu.xy * face_px);
	if (dissolve > 0.5 && bl > 0.001) {
		vec2 q = floor(px * 0.5);
		float n = fract(sin(dot(q + fu.z * 57.0, vec2(12.9898, 78.233))) * 43758.5453) * 0.6 + 0.2 * (sin(q.x * 0.11 + fu.z) * cos(q.y * 0.09) + 1.0);
		bl = step(n + 0.004, bl * 1.004);
	}
	vec2 uv = atlas(fu);
	vec4 a = textureLod(sky_a, uv, 0.0);
	vec4 b = bl > 0.0 ? textureLod(sky_b, uv, 0.0) : a;
	vec3 star = vec3(0.0);
	if (star_k > 0.0 && max(mix_a.x, mix_b.x) > 0.0) {
		vec4 s = textureLod(star_tex, uv, 0.0);
		float tw = 1.0;
		if (s.a < 0.995) {
			float ts = floor(t * 8.0) / 8.0;
			tw = 0.5 + 0.5 * sin(ts * (0.9 + 2.6 * fract(s.a * 37.7)) + s.a * 211.0);
		}
		star = max(s.rgb - (1.0 - tw) * 0.42, 0.0) * mix(vec3(0.86, 0.82, 1.20), vec3(1.10), tw) * star_k;
	}
	vec3 night = vec3(0.0);
	if (max(mix_a.y, mix_b.y) > 0.0) {
		vec3 dc = face_dir((px + 0.5) / face_px, fu.z);
		vec3 mo = vec3(0.0, sin(moon_el), -cos(moon_el));
		float cm = dot(dc, mo);
		float ang = acos(clamp(cm, -1.0, 1.0));
		vec3 da = normalize(dc + (mo - dc * cm) * 0.045 / max(sin(ang), 0.05));
		float w = t * cloud_speed, cw = cos(w), sw = sin(w);
		vec4 cl = textureLod(cloud_tex, atlas(face_uv(vec3(dc.x * cw + dc.z * sw, dc.y, -dc.x * sw + dc.z * cw))), 0.0);
		float ahead = textureLod(cloud_tex, atlas(face_uv(vec3(da.x * cw + da.z * sw, da.y, -da.x * sw + da.z * cw))), 0.0).r;
		vec2 q = vec2(dc.x, dot(dc, vec3(0.0, cos(moon_el), sin(moon_el)))) / max(cm, 0.05) * 57.2958;
		q = vec2(q.x * 0.8829 - q.y * 0.4695, q.x * 0.4695 + q.y * 0.8829);
		float crescent = cm > 0.0 ? smoothstep(12.9, 10.4, length(q)) * smoothstep(8.6, 11.6, length(q - vec2(4.6, 0.575))) : 0.0;
		night = night_clouds(cl, ahead, ang, dc.y, crescent, max(mix_a.z, mix_b.z), flash, px);
		if (bl > 0.0 && bl < 1.0 && dissolve < 0.5 && mix_a.y != mix_b.y) {
			float cover = 0.5 * (1.0 - mix(1.0, cl.g, cl.r)) + 0.3 * cl.r + 0.2 * cl.b + bayer4(px) * 0.12;
			float on = step(mix(1.05, -0.08, mix_b.y > mix_a.y ? bl : 1.0 - bl), cover);
			bl = mix_b.y > mix_a.y ? on : 1.0 - on;
		}
	}
	vec3 ka = mix_a, kb = mix_b;
	vec3 c = mix(layer(a, ka, star, night), layer(b, kb, star, night), bl);
	c *= sky_tint;
	c *= 1.0 - 0.42 * storm * (1.0 - 0.8 * flash);
	c += flash * vec3(0.62, 0.68, 0.86) * 0.74 * (1.0 - mix(ka.y, kb.y, bl));
	return floor(clamp(c, 0.0, 1.0) * levels + 0.5 + bayer4(px) * 0.86) / levels;
}

vec3 sky_paint(vec3 d, float star_k, float t) { return sky_paint_k(d, star_k, t, blend); }
