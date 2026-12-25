shader_type canvas_item;
// What one sees after falling under the map: noise eats the picture, the moon of the nightmare looks through, darkness.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform sampler2D sky_tex : filter_nearest, hint_default_black;
uniform float cover : hint_range(0.0, 1.0) = 0.0;
uniform float lids : hint_range(0.0, 1.0) = 0.0;
uniform float swim : hint_range(0.0, 1.0) = 0.0;
uniform float ghost : hint_range(0.0, 1.0) = 0.0;
uniform float pixel = 5.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

float blot(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 cell = floor(SCREEN_UV * res / pixel);
	float asp = res.x / res.y;
	float t = floor(TIME * 14.0);
	vec2 uv = SCREEN_UV;
	uv.x += sin(uv.y * 9.0 + TIME * 1.9) * 0.012 * swim;
	uv.y += sin(uv.x * 7.0 + TIME * 1.4) * 0.009 * swim;
	vec2 dbl = vec2(0.016 * sin(TIME * 1.1), 0.006) * swim;
	vec3 c = texture(screen_tex, uv).rgb;
	c = mix(c, vec3(texture(screen_tex, uv + dbl).r, c.g, texture(screen_tex, uv - dbl).b), clamp(swim * 1.6, 0.0, 1.0));
	c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(1.35, 0.55, 0.5), 0.45 * swim);
	vec2 q = (SCREEN_UV - 0.5) * vec2(asp, 1.0);
	float edge = length(q) * 0.75;
	float seed = 0.55 * blot(cell * 0.055 + 3.0) + 0.45 * blot(cell * 0.16 + vec2(0.0, t * 0.21));
	float w = cover >= 0.999 ? 1.0 : smoothstep(0.0, 0.35, cover * 1.55 - seed * 0.85 - (0.55 - edge) * 0.35) * step(0.001, cover);
	float on = step(0.002 + 0.997 * hash(cell * 1.7 + vec2(t * 2.1, 5.0)), w);
	float n = hash(cell + vec2(t * 17.1, t * 31.7));
	n *= n;
	vec3 s = mix(vec3(0.02, 0.0, 0.0), vec3(0.62, 0.05, 0.05), n);
	if (ghost > 0.001) {
		vec2 m = q / 1.15;
		vec2 f = vec2(0.5 - m.x * 0.62, 0.268 + m.y * 0.71);
		vec3 sky = texture(sky_tex, (clamp(f, 0.002, 0.998) + vec2(2.0, 1.0)) / vec2(3.0, 2.0)).rgb;
		s = mix(s, sky * sky * 1.1, step(hash(cell * 2.3 + t), ghost * 0.75));
	}
	c = mix(c, s, on);
	float open = (1.0 - lids) * 0.80 - 0.02;
	float lid = abs(floor((SCREEN_UV.y - 0.5) * res.y / pixel) * pixel / res.y) - open * (1.0 - 0.55 * q.x * q.x);
	c *= 1.0 - step(0.0, lid + (hash(cell + 11.0) - 0.5) * 0.02) * step(0.001, lids);
	COLOR = vec4(c, 1.0);
}
