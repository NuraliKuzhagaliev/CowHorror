// The camcorder's flip screen drawn flat over the picture: its pixels, and the crack in its glass.
shader_type canvas_item;

uniform sampler2D crack_tex : source_color, filter_nearest, repeat_disable, hint_default_transparent;
uniform float crack : hint_range(0.0, 1.0) = 0.55;
// As in lcd.gdshader (CamcorderLook.crack_in_its_corner).
uniform vec2 hit_in_texture = vec2(0.0);
uniform vec2 hit_at = vec2(0.0);
uniform float reach = 9.0;

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec3 c = max(texture(TEXTURE, UV).rgb, vec3(0.012, 0.016, 0.026));
	vec2 f = fract(UV * size);
	c *= 1.0 - 0.10 * max(step(0.8, f.x), step(0.8, f.y));
	vec2 from_hit = UV - hit_at;
	vec4 k = texture(crack_tex, hit_in_texture + from_hit);
	float near = 1.0 - smoothstep(reach * 0.55, reach, length(from_hit * vec2(size.x / size.y, 1.0)));
	COLOR = vec4(mix(c, k.rgb * 0.85, k.a * crack * near), 1.0);
}
