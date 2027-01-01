// The whole picture seen through the camcorder: cheap lens, washed out video with grain by day, green NightShot by night,
// the crack in the lens at the right edge.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float amount : hint_range(0.0, 1.0) = 1.0; // 0: without the camera
uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform float glitch : hint_range(0.0, 1.0) = 0.0; // something is near that the picture cannot stand
uniform float dying : hint_range(0.0, 1.0) = 0.0; // NightShot is nearly empty: grain comes up, the picture sinks
uniform float pixel = 2.0; // the size of one video pixel on the screen
uniform sampler2D crack_tex : source_color, filter_nearest, repeat_disable, hint_default_transparent;
uniform float crack : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 q = SCREEN_UV - 0.5;
	float r2 = dot(q, q);
	vec2 uv = SCREEN_UV + q * r2 * 0.10 * amount;
	float t = floor(TIME * 24.0);
	float row = floor(uv.y * res.y / (pixel * 5.0));
	float band = smoothstep(0.05, 0.0, abs(uv.y - (1.0 - fract(TIME * 0.11)))) * (0.06 + glitch);
	uv.x += (hash(vec2(row, t)) - 0.5) * (0.10 * glitch * step(1.0 - 0.45 * glitch, hash(vec2(t, row))) + 0.012 * band);
	vec2 cell = floor(uv * res / pixel);
	vec2 p = (cell + 0.5) * pixel / res;
	float apart = (0.4 + 5.0 * glitch) * pixel / res.x * amount;
	vec3 c = vec3(texture(screen_tex, p + vec2(apart, 0.0)).r, texture(screen_tex, p).g, texture(screen_tex, p - vec2(apart, 0.0)).b);
	float n = hash(cell + vec2(t * 13.7, t * 7.3));
	vec3 day = mix(vec3(dot(c, vec3(0.3, 0.55, 0.15))), c, 0.82) * 1.08 + 0.012;
	// In the dark it opens up, as such cameras do.
	day *= mix(1.5, 1.0, smoothstep(0.02, 0.30, dot(day, vec3(0.3, 0.55, 0.15))));
	day += (n - 0.5) * 0.035;
	float raw = dot(c, vec3(0.35, 0.5, 0.35));
	float l = raw * 1.9 / (1.0 + raw * 1.8);
	l = l * (1.0 - 0.45 * dying) + (n - 0.5) * (0.07 + 0.30 * dying) * (1.15 - l);
	l += 0.22 * smoothstep(0.80, 1.0, raw);
	vec3 green = vec3(l * 0.30, l, l * 0.42) + vec3(0.0, 0.035, 0.012);
	c = mix(day, green, night);
	c *= 1.0 - 0.06 * step(0.5, fract(uv.y * res.y / (pixel * 2.0)));
	c += vec3(0.35, 0.5, 0.4) * band * (0.5 + n);
	c *= 1.0 - smoothstep(0.16, 0.62, r2) * (0.45 + 0.3 * night);
	c = mix(c, vec3(n * 0.8), step(1.0 - 0.25 * glitch * glitch, hash(cell * 0.7 + t)));
	vec4 k = texture(crack_tex, p);
	float lit = 0.10 + 0.75 * max(c.r, max(c.g, c.b));
	c = mix(c, k.rgb * lit * mix(vec3(1.0), vec3(0.45, 1.0, 0.55), night), k.a * crack * 0.62);
	COLOR = vec4(mix(texture(screen_tex, SCREEN_UV).rgb, c, amount), 1.0);
}
