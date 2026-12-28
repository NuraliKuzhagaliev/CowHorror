shader_type spatial;
// Overlays of the ground (sand, soil, trampled grass): a dithered edge in whole texels instead of a see-through film.
render_mode cull_back, diffuse_lambert, specular_disabled;

#include "res://assets/shaders/room_light.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform float texels = 128.0;
uniform float blob_size = 1.1;
uniform float blob = 0.76;

varying vec3 wpos;

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float bayer4(ivec2 p) {
	int x = p.x & 3; int y = p.y & 3; int v = 0;
	v = ((x ^ y) & 1) * 8 + (y & 1) * 4 + (((x ^ y) >> 1) & 1) * 2 + ((y >> 1) & 1);
	return (float(v) + 0.5) / 16.0;
}

void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 tx = floor(UV * texels);
	vec2 wp = floor(wpos.xz * 28.0) / 28.0;
	float n = vn(wp / blob_size) * 0.65 + vn(wp / (blob_size * 0.31) + 7.3) * 0.35;
	n = clamp((n - 0.5) * 1.5 + 0.5, 0.02, 0.98);
	float th = mix(bayer4(ivec2(tx)), n, blob);
	if (COLOR.r < 0.5) { th = 1.0 - th; }
	if (COLOR.a <= th) { discard; }
	ALBEDO = texture(albedo_tex, UV).rgb;
	ROUGHNESS = 1.0;
	AO = room_before(VERTEX, NORMAL, INV_VIEW_MATRIX).x;
	AO_LIGHT_AFFECT = 0.0;
}
