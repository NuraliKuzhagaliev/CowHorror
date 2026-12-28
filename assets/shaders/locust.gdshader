// One locust of the swarm near the eye: a few triangles with beating wings. UV2.x: 0 body, 1 wing; UV2.y: metres from the
// hinge. INSTANCE_CUSTOM: see locust_path.gdshaderinc.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

#include "res://assets/shaders/locust_path.gdshaderinc"

uniform float size = 1.5;
varying vec3 paint;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	vec4 place = swarm_place(seed);
	float beat = hops > 0.0 ? 0.15 : sin(TIME * 47.0 + seed.w * 300.0);
	vec3 at = VERTEX;
	at.y += UV2.x * UV2.y * beat * 1.1;
	at.x -= UV2.x * sign(at.x) * UV2.y * abs(beat) * 0.35;
	// Never quite straight: tumbling, late, in a hurry.
	float roll = sin(TIME * 7.0 + seed.y * 60.0) * 0.6;
	float turn = sin(TIME * 5.0 + seed.x * 80.0) * 0.45;
	float nod = sin(TIME * 9.0 + seed.z * 70.0) * 0.4;
	mat3 r = mat3(vec3(cos(roll), sin(roll), 0.0), vec3(-sin(roll), cos(roll), 0.0), vec3(0.0, 0.0, 1.0));
	mat3 y = mat3(vec3(cos(turn), 0.0, -sin(turn)), vec3(0.0, 1.0, 0.0), vec3(sin(turn), 0.0, cos(turn)));
	mat3 x = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(nod), sin(nod)), vec3(0.0, -sin(nod), cos(nod)));
	mat3 all = y * x * r;
	float big = size * mix(0.75, 1.3, seed.w) * place.w;
	VERTEX = place.xyz + all * at * big;
	NORMAL = all * NORMAL;
	paint = COLOR.rgb * mix(0.7, 1.15, seed.y);
}

void fragment() {
	ALBEDO = paint;
	BACKLIGHT = paint * 0.6;
	EMISSION = paint * 0.035;
	ROUGHNESS = 1.0;
}
