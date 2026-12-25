shader_type spatial;
// The halo of a street lamp (faces the eye) and the cone of light under it (MapDress).
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D halo_tex : filter_nearest, repeat_disable, hint_default_white;
uniform vec4 color : source_color = vec4(1.0, 0.6, 0.25, 1.0);
uniform float power = 1.0;
uniform float range_m = 170.0;
uniform bool cone = false;
varying float dist;
varying float side;

float bayer4(vec2 p) {
	int x = int(p.x) & 3; int y = int(p.y) & 3;
	int v = ((x ^ y) & 1) * 8 + (y & 1) * 4 + (((x ^ y) >> 1) & 1) * 2 + ((y >> 1) & 1);
	return (float(v) + 0.5) / 16.0 - 0.5;
}

void vertex() {
	if (!cone) {
		float s = length(MODEL_MATRIX[0].xyz);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
	}
	dist = length((MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz);
	side = length(CAMERA_POSITION_WORLD.xz - MODEL_MATRIX[3].xz);
}

void fragment() {
	float a;
	if (cone) {
		float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.7);
		float v = UV.y * 2.0;
		a = edge * pow(clamp(1.0 - v, 0.0, 1.0), 1.6) * smoothstep(0.0, 0.04, v) * smoothstep(3.6, 11.0, side);
		a = floor(a * 12.0 + 0.5 + bayer4(floor(FRAGCOORD.xy / 2.0))) / 12.0;
	} else {
		a = texture(halo_tex, UV).r * smoothstep(0.6, 2.5, dist);
	}
	float far = clamp(1.0 - dist / range_m, 0.0, 1.0);
	ALBEDO = color.rgb * max(a, 0.0) * power * sqrt(far);
}
