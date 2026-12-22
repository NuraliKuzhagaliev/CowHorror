// The sleeper's picture. The harder they are woken (pressure) the more it swims: waves, split colours, a red vignette.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float pressure : hint_range(0.0, 1.0) = 0.0;
uniform float calm : hint_range(0.0, 1.0) = 0.0;
// How far the eyes are shut (falling asleep, dying, waking).
uniform float shut : hint_range(0.0, 1.0) = 0.0;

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
	float lids = smoothstep(0.0, 0.12, (1.0 - shut) * 0.62 - abs(SCREEN_UV.y - 0.5));
	COLOR = vec4(c * lids, 1.0);
}
