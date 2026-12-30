shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// The print of a wet hand on wood or paint: it makes dark what it lies on, and shines. It dries from the edges, the first of a trail first.

uniform sampler2D hand : filter_nearest, repeat_disable;
// 0 just made, 1 dry.
uniform float dry : hint_range(0.0, 1.0) = 0.0;
uniform vec3 colour : source_color = vec3(0.012, 0.012, 0.014);
uniform float strength : hint_range(0.0, 1.0) = 0.78;

varying float order;

void vertex() {
	order = INSTANCE_CUSTOM.r;
}

void fragment() {
	float wet = clamp(1.6 - dry * 2.6 + order * 0.9, 0.0, 1.0);
	float on = texture(hand, UV).r;
	ALBEDO = colour;
	ROUGHNESS = 0.12;
	SPECULAR = 0.7;
	ALPHA = smoothstep(1.02 - wet, 1.35 - wet, on) * strength;
}
