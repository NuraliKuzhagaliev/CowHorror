// The glow round the lamp on the back of the phone: the case hides its middle, the edge of it shows that the lamp is on.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(0.80, 0.90, 1.0);
uniform float power : hint_range(0.0, 2.0) = 1.0;
uniform float cells = 64.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

float bayer(vec2 c) {
	ivec2 p = ivec2(mod(c, 4.0));
	int m[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[p.y * 4 + p.x]) + 0.5) / 16.0;
}

void fragment() {
	vec2 cell = floor(UV * cells);
	vec2 q = (cell + 0.5) / cells * 2.0 - 1.0;
	float r = length(q);
	float g = 1.05 * pow(max(0.0, 1.0 - r), 2.0);
	// Six thin rays.
	g += 0.30 * pow(max(0.0, 1.0 - r), 1.1) * pow(abs(cos(atan(q.y, q.x) * 3.0 + 0.4)), 22.0);
	ALBEDO = color * floor(g * power * 7.0 + bayer(cell)) / 7.0;
}
