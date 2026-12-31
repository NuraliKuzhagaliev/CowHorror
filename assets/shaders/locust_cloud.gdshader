// A cloud of locusts round a lamp (WindowLocusts): each on its own crooked circle, looking where it flies, bumping in at the
// light and out again. `there`: 0 none, 1 all. When the lamp dies they all go the same way, over the road and into the dark.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled, shadows_disabled;

uniform float there = 0.0;
uniform bool scatters = false;
uniform float size = 2.3;
uniform vec3 off = vec3(0.6, 0.25, -1.0);
varying vec3 paint;
varying float glow;

vec3 place(vec4 own, float time) {
	float t = time * mix(1.6, 3.0, own.x) * (own.z > 0.5 ? 1.0 : -1.0) + own.y * 40.0;
	float wide = mix(0.45, 1.9, own.z * own.z) * (1.0 + 0.35 * sin(time * 1.1 + own.x * 20.0));
	// Now and then one dives at the glass.
	wide *= 1.0 - 0.8 * pow(max(sin(time * 0.9 + own.y * 30.0), 0.0), 12.0);
	return vec3(cos(t) * wide, sin(t * 0.63 + own.x * 6.3) * 0.5 - 0.35 * own.z, sin(t) * wide) + 0.12 * vec3(sin(t * 5.1), cos(t * 4.3), sin(t * 3.7));
}

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	float shown = scatters ? step(0.001, there) : smoothstep(own.w, own.w + 0.06, there);
	vec3 here = place(own, TIME);
	vec3 way = place(own, TIME + 0.03) - here;
	if (scatters) {
		float gone = (1.0 - there) * (1.0 - there);
		here += normalize(off) * gone * mix(5.0, 11.0, own.x);
		way = mix(way, off, smoothstep(0.0, 0.2, 1.0 - there));
		shown *= smoothstep(0.0, 0.25, there);
	} else {
		here *= mix(3.5, 1.0, shown);
	}
	vec3 ahead = normalize(way + vec3(0.0001));
	vec3 side = normalize(cross(ahead, vec3(0.0, 1.0, 0.0)) + vec3(0.0001));
	vec3 up = cross(side, ahead);
	float beat = sin(TIME * 49.0 + own.w * 300.0);
	vec3 at = VERTEX;
	at.y += UV2.x * UV2.y * beat * 1.2;
	at.x -= UV2.x * sign(at.x) * UV2.y * abs(beat) * 0.35;
	at *= size * mix(0.8, 1.25, own.y) * shown;
	VERTEX = here + side * at.x + up * at.y - ahead * at.z;
	NORMAL = side * NORMAL.x + up * NORMAL.y - ahead * NORMAL.z;
	paint = COLOR.rgb * mix(0.7, 1.15, own.y);
	// Near the lamp they burn white, further out they are dark specks.
	glow = scatters ? 0.0 : clamp(1.0 - length(here) / 1.9, 0.0, 1.0);
}

void fragment() {
	ALBEDO = paint;
	BACKLIGHT = paint;
	EMISSION = paint * (0.03 + 0.9 * glow * glow);
	ROUGHNESS = 1.0;
}
