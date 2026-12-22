shader_type spatial;
// CowHorror v15: кассир выбегает чёрным, как сгусток мглы, и его настоящая текстура проступает пятнами.
// reveal 0 — сплошная чернота с дрожащим краем, 1 — обычная модель.
render_mode cull_disabled, specular_disabled;
uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float reveal : hint_range(0.0, 1.0) = 0.0;
varying vec3 opos;

float h(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float vn(vec3 p) {
	vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1, 0, 0)), f.x), mix(h(i + vec3(0, 1, 0)), h(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h(i + vec3(0, 0, 1)), h(i + vec3(1, 0, 1)), f.x), mix(h(i + vec3(0, 1, 1)), h(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	opos = VERTEX;
	float w = vn(VERTEX * 6.0 + vec3(0.0, -TIME * 5.0, TIME * 2.0)) - 0.35;
	VERTEX += NORMAL * max(w, 0.0) * 0.14 * (1.0 - reveal);
}

void fragment() {
	vec4 t = texture(albedo_tex, UV) * tint;
	vec3 c = floor(opos * 26.0) / 26.0;                       // крупные «пиксели», как у PS1
	float n = vn(c * 5.0) * 0.65 + vn(c * 13.0 + 7.0) * 0.35;
	float k = smoothstep(n - 0.08, n + 0.10, reveal * 1.25 - 0.12);
	k = floor(k * 5.0 + 0.5) / 5.0;
	ALBEDO = t.rgb * k;
	ROUGHNESS = 1.0;
	// пока он чёрный, свет ламп его не берёт
	AO = k; AO_LIGHT_AFFECT = 1.0;
	EMISSION = vec3(0.0);
}
