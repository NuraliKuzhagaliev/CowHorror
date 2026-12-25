// The walls of the holes in a dream: the plain picture of the earth, concrete or boards, darker by steps with the depth
// (after the artist's shader of map set v20).
shader_type spatial;
render_mode cull_disabled, shadows_disabled;

uniform sampler2D tex : source_color, filter_nearest, repeat_enable;
// The larger, the sooner it is dark.
uniform float fade = 0.42;

varying float depth;

void vertex() {
	depth = max(-VERTEX.y, 0.0);
}

void fragment() {
	float light = floor(exp(-depth * fade) * 9.0 + 0.5) / 9.0;
	vec3 colour = texture(tex, UV).rgb;
	ALBEDO = colour * light;
	EMISSION = colour * vec3(0.10, 0.018, 0.012) * light * light;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
