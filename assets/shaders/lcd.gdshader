// A small liquid crystal screen of 2006 (the phone, the flip screen of the camcorder): visible pixels, a dark blue black,
// colours that wash out when it is seen from the side, cracks in the glass.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;

uniform sampler2D screen : source_color, filter_nearest, repeat_disable, hint_default_black;
uniform vec2 pixels = vec2(128.0, 160.0);
uniform float backlight : hint_range(0.0, 1.0) = 1.0;
uniform float glitch : hint_range(0.0, 1.0) = 0.0;
uniform float gamma = 1.0; // under 1: the shadows of a live picture are lifted
uniform sampler2D crack_tex : source_color, filter_nearest, repeat_disable, hint_default_transparent;
uniform float crack : hint_range(0.0, 1.0) = 0.0;
// Where the glass was hit in the texture and where that is here; the crack runs no further from it than `reach` (heights of the screen).
uniform vec2 hit_in_texture = vec2(0.0);
uniform vec2 hit_at = vec2(0.0);
uniform float reach = 9.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float t = floor(TIME * 12.0);
	float row = floor(uv.y * pixels.y / 4.0);
	uv.x = fract(uv.x + step(1.0 - 0.35 * glitch, hash(vec2(row, t))) * (hash(vec2(t, row)) - 0.5) * 0.5 * glitch);
	vec3 c = pow(texture(screen, uv).rgb, vec3(gamma));
	vec2 cell = floor(UV * pixels);
	c = mix(c, vec3(hash(cell + t)) * vec3(0.8, 0.9, 1.0), step(hash(cell * 1.3 + t * 3.0), glitch * glitch * 0.55));
	float side = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	c = max(c, vec3(0.010, 0.013, 0.022));
	c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(0.75, 0.85, 1.15) + 0.02, smoothstep(0.35, 0.95, side) * 0.75);
	// The grid between the pixels shows only from close by.
	vec2 f = fract(UV * pixels);
	float near = clamp(1.0 - fwidth(UV.x * pixels.x) * 2.2, 0.0, 1.0);
	c *= 1.0 - near * 0.22 * max(step(0.86, f.x), step(0.86, f.y));
	c *= mix(0.045, 1.0, backlight);
	vec2 from_hit = UV - hit_at;
	vec4 k = texture(crack_tex, hit_in_texture + from_hit);
	float close_to_it = 1.0 - smoothstep(reach * 0.55, reach, length(from_hit * vec2(pixels.x / pixels.y, 1.0)));
	ALBEDO = mix(c, k.rgb * mix(0.10, 0.85, backlight), k.a * crack * close_to_it);
}
