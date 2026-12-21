shader_type spatial;
render_mode cull_disabled, specular_disabled;
// A body going into a mouth (CowFarmerFight): everything below `cut_height` (world metres) is not drawn, so the part
// that is already inside her is gone. The rest is drawn like the PS1 material: flat colour times a nearest texture.

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_enable;
uniform bool use_texture = false;
uniform float cut_height = -10000.0;

varying float world_height;

void vertex() {
	world_height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	if (world_height < cut_height) {
		discard;
	}
	vec3 colour = albedo.rgb;
	if (use_texture) {
		colour *= texture(albedo_tex, UV).rgb;
	}
	ALBEDO = colour;
	ROUGHNESS = 1.0;
}
