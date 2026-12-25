// The camcorder's flip screen drawn flat over the picture: its pixels, and the crack in its glass.
shader_type canvas_item;

uniform sampler2D crack_tex : source_color, filter_nearest, repeat_disable, hint_default_transparent;
uniform float crack : hint_range(0.0, 1.0) = 0.3; // paler than on the closed screen: the files have to be read

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec3 c = max(texture(TEXTURE, UV).rgb, vec3(0.012, 0.016, 0.026));
	vec2 f = fract(UV * size);
	c *= 1.0 - 0.14 * max(step(0.8, f.x), step(0.8, f.y));
	vec4 k = texture(crack_tex, UV);
	COLOR = vec4(mix(c, k.rgb * 0.85, k.a * crack), 1.0);
}
