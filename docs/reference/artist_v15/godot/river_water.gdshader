// CowHorror: река «течёт» по кругу — два слоя текстуры воды сдвигаются по течению с разной скоростью,
// лёгкая рябь вершин и мерцающие блики. Пиксели чёткие (Nearest), как у всего PSX-окружения.
// Ставит cowhorror_setup.gd на материалы воды (mat_water_river, mat_l3_water).
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec2 flow_dir = vec2(1.0, 0.0);      // в мировых X/Z: куда течёт
uniform float flow_speed = 0.45;             // м/с
uniform float tile = 6.0;                    // метров на текстуру
uniform float ripple_amp = 0.035;
uniform float ripple_len = 6.0;
uniform float sparkle = 0.10;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w = sin(wpos.x / ripple_len * 6.2832 + TIME * 1.3) * cos(wpos.z / (ripple_len * 1.4) * 6.2832 - TIME * 0.9);
	VERTEX.y += w * ripple_amp;
}

void fragment() {
	vec2 d = normalize(flow_dir);
	vec2 side = vec2(-d.y, d.x);
	vec2 uv = wpos.xz / tile;
	vec2 a_uv = uv + d * TIME * flow_speed / tile;
	vec2 b_uv = uv * 1.37 + vec2(0.31, 0.17) + d * TIME * flow_speed * 0.6 / tile + side * sin(TIME * 0.21) * 0.04;
	vec3 a = texture(albedo_tex, a_uv).rgb;
	vec3 b = texture(albedo_tex, b_uv).rgb;
	vec3 c = mix(a, b, 0.5);
	float lum = dot(c, vec3(0.333));
	float sp = step(0.86, fract(lum * 3.0 + 0.25 * sin(TIME * 1.7 + wpos.x * 0.6 + wpos.z * 0.35)));
	ALBEDO = c * tint.rgb + sp * sparkle;
	ROUGHNESS = 0.4;
	SPECULAR = 0.35;
}
