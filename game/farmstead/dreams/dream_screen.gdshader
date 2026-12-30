// The sleeper's picture. The harder they are woken (pressure) the more it swims: waves, split colours, a red vignette.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float pressure : hint_range(0.0, 1.0) = 0.0;
uniform float calm : hint_range(0.0, 1.0) = 0.0;
// How far the eyes are shut (falling asleep, dying, waking).
uniform float shut : hint_range(0.0, 1.0) = 0.0;

// 1: seen as a camera films it: lines, noise, a red dot.
uniform float tape : hint_range(0.0, 1.0) = 0.0;

float dust(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

vec3 on_tape(vec2 uv, float time) {
	vec2 whole = uv;
	float beat = floor(time * 12.0);
	vec2 cell = floor(uv * vec2(320.0, 180.0));
	uv.x += (dust(vec2(cell.y, beat)) - 0.5) * 0.004 + 0.02 * step(0.965, dust(vec2(floor(uv.y * 24.0), beat)));
	vec3 c = vec3(texture(screen_tex, uv + vec2(0.003, 0.0)).r, texture(screen_tex, uv).g, texture(screen_tex, uv - vec2(0.003, 0.0)).b);
	c = mix(vec3(dot(c, vec3(0.3, 0.55, 0.15))), c, 0.35) * vec3(0.9, 1.05, 1.1) * 1.35 + 0.03;
	c *= 0.86 + 0.14 * step(0.5, fract(cell.y * 0.5));
	c += (dust(cell + beat) - 0.5) * 0.09;
	// The red dot in the corner burns.
	vec2 dot_at = (floor(whole * vec2(320.0, 180.0)) - vec2(26.0, 20.0));
	return mix(c, vec3(0.95, 0.1, 0.07), step(length(dot_at), 4.5));
}

void fragment() {
	float k = calm + pressure;
	vec2 uv = SCREEN_UV;
	uv.x += sin(uv.y * 18.0 + TIME * 2.3) * 0.004 * k;
	uv.y += sin(uv.x * 11.0 + TIME * 1.7) * 0.003 * k;
	float sh = 0.004 * pressure;
	vec3 c = vec3(texture(screen_tex, uv + vec2(sh, 0.0)).r, texture(screen_tex, uv).g, texture(screen_tex, uv - vec2(sh, 0.0)).b);
	float d = distance(SCREEN_UV, vec2(0.5));
	float vig = smoothstep(0.35 - 0.15 * k + 0.05 * sin(TIME * 1.3), 0.8, d);
	c = mix(c, vec3(0.25, 0.0, 0.0) * (1.0 - vig), vig * min(k * 2.0, 1.0));
	if (tape > 0.5) {
		c = on_tape(SCREEN_UV, TIME);
	}
	float lids = smoothstep(0.0, 0.12, (1.0 - shut) * 0.62 - abs(SCREEN_UV.y - 0.5));
	COLOR = vec4(c * lids, 1.0);
}
