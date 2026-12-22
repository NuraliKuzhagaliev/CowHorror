// CowHorror v8.1: эффект стресса/страха на экране. stress 0..1:
//  0,0–0,3 — ничего; 0,3–0,7 — лёгкая «муть»: размытие, двоение, виньетка, чуть меньше цвета;
//  0,7–1,0 — шторм: картинку «качает», двоение сильнее, края темнеют, пульс (удары сердца) по краям.
// Ставит stress_fx.gd (ColorRect на весь экран).
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float stress : hint_range(0.0, 1.0) = 0.0;
uniform float pulse = 0.0;       // 0..1, удар сердца (stress_fx.gd)

void fragment() {
	float s = smoothstep(0.25, 1.0, stress);
	float storm = smoothstep(0.7, 1.0, stress);
	vec2 uv = SCREEN_UV;
	// качка
	uv += vec2(sin(TIME * 1.7 + uv.y * 3.0), cos(TIME * 1.3 + uv.x * 2.0)) * 0.006 * storm;
	// размытие (mip) + двоение
	float lod = 2.5 * s;
	vec2 off = vec2(0.006 + 0.012 * storm, 0.002) * s * (0.7 + 0.3 * sin(TIME * 2.1));
	vec3 a = textureLod(screen_tex, uv, lod).rgb;
	vec3 b = textureLod(screen_tex, uv + off, lod).rgb;
	vec3 col = mix(a, (a + b) * 0.5, 0.6 * s);
	// меньше цвета
	float g = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, vec3(g), 0.45 * s);
	// виньетка + пульс
	float r = length(SCREEN_UV - 0.5) * 1.414;
	float vig = smoothstep(0.35, 1.0, r) * (0.55 * s + 0.35 * pulse * s);
	col *= 1.0 - vig;
	col = mix(col, col * vec3(1.0, 0.75, 0.72), 0.25 * pulse * storm);
	COLOR = vec4(col, 1.0);
}
