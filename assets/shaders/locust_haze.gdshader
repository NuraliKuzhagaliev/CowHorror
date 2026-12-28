// The dark dust that comes with the swarm: big soft puffs that swallow what is behind them.
shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, shadows_disabled;

#include "res://assets/shaders/locust_path.gdshaderinc"

uniform sampler2D puff : source_color, filter_linear, repeat_disable;
uniform vec4 colour : source_color = vec4(0.05, 0.042, 0.03, 0.62);
uniform float size = 5.0;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	vec4 place = swarm_place(seed);
	mat3 back = transpose(mat3(MODEL_MATRIX));
	float big = size * mix(0.7, 1.4, seed.w) * place.w;
	VERTEX = place.xyz + vec3(0.0, 0.8, 0.0) + back * (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * big;
}

void fragment() {
	float cover = texture(puff, UV).a;
	ALBEDO = colour.rgb;
	ALPHA = cover * colour.a * smoothstep(0.6, 3.0, length(VERTEX));
}
