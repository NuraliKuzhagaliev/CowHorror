// CowHorror: экран спящего игрока. Чем сильнее его будят (pressure), тем сильнее плывёт картинка:
// волна, расслоение цветов, красная виньетка, «дыхание» тьмы по краям.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float pressure : hint_range(0.0, 1.0) = 0.0;
uniform float calm : hint_range(0.0, 1.0) = 0.25;      // лёгкий «сонный» эффект даже без давления

void fragment() {
	float k = calm + pressure;
	vec2 uv = SCREEN_UV;
	uv.x += sin(uv.y * 18.0 + TIME * 2.3) * 0.004 * k;
	uv.y += sin(uv.x * 11.0 + TIME * 1.7) * 0.003 * k;
	float sh = 0.004 * pressure;
	vec3 c = vec3(texture(screen_tex, uv + vec2(sh, 0.0)).r, texture(screen_tex, uv).g, texture(screen_tex, uv - vec2(sh, 0.0)).b);
	float d = distance(SCREEN_UV, vec2(0.5));
	float vig = smoothstep(0.35 - 0.15 * k + 0.05 * sin(TIME * 1.3), 0.8, d);
	c = mix(c, vec3(0.25, 0.0, 0.0) * (1.0 - vig), vig * (0.5 + 0.5 * k));
	COLOR = vec4(c, 1.0);
}
