// A clump of the swarm, some two dozen insects on one card that faces the eye. Two pictures side by side: wings up, down.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

#include "res://assets/shaders/locust_path.gdshaderinc"

uniform sampler2D clump : source_color, filter_nearest, repeat_disable;
uniform float size = 1.25;
varying float shade;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	vec4 place = swarm_place(seed);
	mat3 back = transpose(mat3(MODEL_MATRIX));
	// Heads the way they fly, whichever side one looks from.
	float flow = -dot(MODEL_MATRIX[2].xyz, INV_VIEW_MATRIX[0].xyz);
	float tilt = (seed.w - 0.5) * 1.3;
	vec2 corner = mat2(vec2(cos(tilt), sin(tilt)), vec2(-sin(tilt), cos(tilt))) * VERTEX.xy;
	float big = size * mix(0.7, 1.35, seed.y) * place.w;
	VERTEX = place.xyz + back * (INV_VIEW_MATRIX[0].xyz * corner.x + INV_VIEW_MATRIX[1].xyz * corner.y) * big;
	NORMAL = back * normalize(vec3(0.0, 0.75, 0.0) + INV_VIEW_MATRIX[2].xyz * 0.5);
	float frame = step(0.0, sin(TIME * 41.0 + seed.x * 200.0));
	UV = vec2(((flow >= 0.0 ? UV.x : 1.0 - UV.x) + frame) * 0.5, seed.z > 0.5 ? UV.y : 1.0 - UV.y);
	shade = mix(0.65, 1.1, seed.w);
}

void fragment() {
	vec4 texel = texture(clump, UV);
	if (texel.a < 0.5) {
		discard;
	}
	ALBEDO = texel.rgb * shade;
	BACKLIGHT = texel.rgb * 0.5;
	EMISSION = texel.rgb * 0.03;
	ROUGHNESS = 1.0;
}
