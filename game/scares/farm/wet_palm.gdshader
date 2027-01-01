shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// The print of a wet hand on wood or paint: it makes dark what it lies on, and shines.

uniform sampler2D hand : filter_nearest, repeat_disable;
uniform vec3 colour : source_color = vec3(0.012, 0.012, 0.014);
uniform float strength : hint_range(0.0, 1.0) = 0.78;

void fragment() {
	float on = texture(hand, UV).r;
	ALBEDO = colour;
	ROUGHNESS = 0.12;
	SPECULAR = 0.7;
	ALPHA = smoothstep(0.02, 0.35, on) * strength;
}
