shader_type spatial;
// The shimmering film over the names on the road signs.
render_mode cull_disabled, shadows_disabled;
uniform sampler2D sign_tex : source_color, filter_nearest, repeat_disable;
uniform vec4 uv_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform float aspect = 5.0;
uniform float rows = 6.0;
uniform float show : hint_range(0.0, 1.0) = 0.33;
uniform float film : hint_range(0.0, 1.0) = 0.58;
uniform float glow = 0.05;
varying vec3 wp;
varying vec3 wn;

float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec3 rainbow(float t) { return 0.5 + 0.5 * cos(6.28318 * (t + vec3(0.0, 0.33, 0.67))); }

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec2 lo = clamp((UV - uv_rect.xy) / uv_rect.zw, 0.0, 1.0);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), wn));
	float ax = dot(v, right);
	float ay = v.y;
	vec2 grid = vec2(rows * aspect, rows);

	vec2 slide = vec2(ax, ay) * 1.6;
	vec2 p = lo * grid + slide;
	vec2 cell = floor(p);
	float r = h1(cell);
	vec3 m = vec3(0.0);
	for (int i = 0; i < 3; i++) {
		for (int j = 0; j < 3; j++) {
			vec2 q = (cell + (vec2(float(i), float(j)) + 0.5) / 3.0 - slide) / grid;
			m += texture(sign_tex, uv_rect.xy + clamp(q, 0.02, 0.98) * uv_rect.zw).rgb;
		}
	}
	m /= 9.0;

	float line = floor(lo.y * rows * 3.0);
	float jit = (h1(vec2(line, floor(TIME * 2.5))) - 0.5) * 0.02 + (h1(vec2(line, 7.0)) - 0.5) * 0.03 * ax;
	vec3 s = texture(sign_tex, uv_rect.xy + clamp(lo + vec2(jit, 0.0), 0.01, 0.99) * uv_rect.zw).rgb;
	float win = 0.5 + 0.5 * cos(6.28318 * (lo.x * 1.1 + lo.y * 0.25 - ax * 1.3 - ay * 0.5));
	vec3 base = mix(m, s, clamp(show * (0.55 + 0.9 * win), 0.0, 1.0));

	vec2 fine = (floor(lo * grid * 5.0) + 0.5) / (grid * 5.0);
	float wave = sin(fine.x * aspect * 2.1 + fine.y * 2.6 + ax * 5.0) * 0.07 + sin(fine.x * aspect * 4.7 - fine.y * 3.4 - ay * 7.0) * 0.04;
	float hue = fine.x * 1.05 + fine.y * 0.3 + wave + ax * 1.7 + ay * 1.1 + r * 0.05 + TIME * 0.02;
	vec3 rb = floor(rainbow(floor(hue * 28.0) / 28.0) * 12.0 + 0.5) / 12.0;
	float fres = pow(1.0 - clamp(abs(dot(v, wn)), 0.0, 1.0), 1.5);
	float glint = pow(max(0.0, cos(6.28318 * (r + ax * 2.2 + ay * 1.3))), 14.0) * 0.45;
	float sheen = fract(fine.x * 0.8 + fine.y * 0.22 - ax * 1.15 - ay * 0.6 + wave * 0.6);
	glint += smoothstep(0.42, 0.5, sheen) * (1.0 - smoothstep(0.5, 0.58, sheen)) * 0.9;
	float k = clamp(film * (0.55 + 0.55 * fres + 0.12 * r), 0.0, 0.85);
	float lum = dot(base, vec3(0.3, 0.6, 0.1));
	vec3 col = mix(base, rb * (0.35 + 0.75 * lum) + 0.1, k);
	ALBEDO = clamp(col + glint * 0.32, 0.0, 1.0);
	EMISSION = rb * glow * (0.5 + fres) + vec3(glint * glow * 3.0);
	ROUGHNESS = 0.45;
	SPECULAR = 0.35;
}
