// CowHorror v8.1: «сверхтёмная» зона — шар непроглядной тьмы у погасшего фонаря, внутри стоит корова.
// Плотность считается по длине луча камеры внутри шара (с учётом того, что за ней), поэтому край мягкий,
// а середина — абсолютно чёрная: ничего не видно, даже против света. Работает и когда камера внутри.
// strength 1 → 0 (Tween) — тьма рассеивается, когда корова выходит. Ставит cowhorror_setup.gd на mat_fx_darkness_void.
shader_type spatial;
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, blend_mix, shadows_disabled, fog_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform float density = 0.55;          // на метр
uniform float edge_soft : hint_range(0.05, 1.0) = 0.45;   // доля радиуса — мягкий край (без «шарика»)
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform vec4 void_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);

varying vec3 c_ws;
varying float r_ws;

void vertex() {
	c_ws = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	r_ws = length((MODEL_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
}

void fragment() {
	float d = texture(depth_tex, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, d) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, d);
#endif
	vec4 vp = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	vp.xyz /= vp.w;
	float scene_t = length(vp.xyz);
	vec3 ro = CAMERA_POSITION_WORLD;
	vec3 rd = normalize((INV_VIEW_MATRIX * vec4(normalize(vp.xyz), 0.0)).xyz);
	vec3 oc = ro - c_ws;
	float b = dot(oc, rd);
	float c = dot(oc, oc) - r_ws * r_ws;
	float h = b * b - c;
	if (h < 0.0) {
		discard;
	}
	h = sqrt(h);
	float t0 = max(-b - h, 0.0);
	float t1 = min(-b + h, scene_t);
	float thick = max(t1 - t0, 0.0);
	float miss = sqrt(max(dot(oc, oc) - b * b, 0.0));             // как близко луч проходит к центру
	float rim = 1.0 - smoothstep(r_ws * (1.0 - edge_soft), r_ws * 0.97, miss);
	float a = (1.0 - exp(-density * thick)) * rim;
	ALBEDO = void_color.rgb;
	ALPHA = clamp(a * strength, 0.0, 1.0);
}
