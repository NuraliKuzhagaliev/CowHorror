shader_type spatial;
// Water in a clear bottle (game/items/liquid.gd): everything of the room inside that is over the water is left out; what
// is then seen of its far inner side is drawn as the water's top.
render_mode cull_disabled, specular_disabled, shadows_disabled;

uniform vec3 water : source_color = vec3(0.17, 0.40, 0.52);
uniform vec3 top : source_color = vec3(0.42, 0.66, 0.76);
// The water's own up (in the bottle's space) and how far along it, from the middle, the water goes.
uniform vec4 surface = vec4(0.0, 1.0, 0.0, 0.0);

varying vec3 here;

void vertex() {
	here = VERTEX;
}

void fragment() {
	if (dot(here, surface.xyz) > surface.w) {
		discard;
	}
	ALBEDO = FRONT_FACING ? water : top;
	ROUGHNESS = 1.0;
	if (!FRONT_FACING) {
		NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(surface.xyz, 0.0)).xyz);
	}
}
