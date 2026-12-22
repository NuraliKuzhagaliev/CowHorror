// CowHorror: поля и трава колышутся от ветра (циклично), PSX-вид: чёткие пиксели, вырезка по альфе.
// Ставит cowhorror_setup.gd на материалы полей (кукуруза, пшеница, подсолнух, клочки травы, камыш, колючки).
// Низ карточки стоит на месте, верх качается; волна «ветра» бежит по полю (зависит от мировой позиции).
// Ближние к камере стебли растворяются растр-дизерингом, чтобы в кукурузе было видно, куда идёшь.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_lambert, specular_disabled;

uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap;
uniform float sway = 0.18;          // качание верхушки, м
uniform float speed = 1.2;          // скорость ветра
uniform float wave = 0.08;          // длина «волны» по полю (меньше — шире волна)
uniform vec3 wind_dir = vec3(1.0, 0.0, 0.35);
uniform float uv_cells = 1.0;       // карточки из атласа по вертикали (клочки травы — 2)
uniform bool near_fade = true;
uniform float fade_min = 0.6;
uniform float fade_max = 3.0;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float x = (1.0 - UV.y) * uv_cells;
	float h = uv_cells > 1.5 ? x - floor(x) : clamp(x, 0.0, 1.0);
	float t = TIME * speed;
	float ph = dot(wp.xz, normalize(wind_dir.xz)) * wave;
	float g = sin(t - ph * 6.2831) * 0.65 + sin(t * 2.7 + wp.x * 0.73 + wp.z * 1.11) * 0.25 + 0.35;
	vec3 off = normalize(wind_dir) * g * sway * h * h;
	off.y -= abs(g) * sway * 0.15 * h * h;             // верхушка чуть клонится вниз
	VERTEX += (inverse(MODEL_MATRIX) * vec4(off, 0.0)).xyz;
}

void fragment() {
	vec4 c = texture(albedo_tex, UV);
	if (c.a < 0.5) {
		discard;
	}
	if (near_fade) {
		float f = clamp((length(VERTEX) - fade_min) / max(0.01, fade_max - fade_min), 0.0, 1.0);
		float th = fract(sin(dot(floor(FRAGCOORD.xy), vec2(12.9898, 78.233))) * 43758.5453);
		if (f < th) {
			discard;
		}
	}
	ALBEDO = c.rgb;
	ROUGHNESS = 1.0;
}
