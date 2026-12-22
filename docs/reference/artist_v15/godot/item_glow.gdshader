shader_type spatial;
// CowHorror v15: еле заметная аура предмета, который можно взять. Вешается поверх (material_overlay), модель не меняет.
render_mode blend_add, unshaded, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 glow_color : source_color = vec3(1.0, 0.86, 0.58);
uniform float strength : hint_range(0.0, 2.0) = 0.22;   // обычная сила
uniform float focus : hint_range(0.0, 1.0) = 0.0;       // 1 — игрок навёл прицел
uniform float near_m = 1.5;                             // ближе — в полную силу
uniform float far_m = 7.0;                              // дальше — не видно
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += NORMAL * 0.0012;
}

void fragment() {
	float d = distance(wpos, CAMERA_POSITION_WORLD);
	float a = 1.0 - smoothstep(near_m, far_m, d);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	float pulse = 0.72 + 0.28 * sin(TIME * 2.1);
	float k = strength * (0.28 + rim) * pulse * a;
	k += focus * (0.10 + rim * 0.5) * a;
	ALBEDO = glow_color * k;
}
