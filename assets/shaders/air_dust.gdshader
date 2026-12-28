shader_type spatial;
// Dust in the air, seen only where a light is (AirDust): the specks hang in a box round the eye, wrapped in the world, so
// they stay where they are when one walks. A speck is never under one pixel of the 640x360 picture. The last ones fall
// from the ceiling where somebody has stepped above (AirDust.fall).
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled, skip_vertex_transform;

const int LIGHTS = 6;
const int FALLS = 6;
const vec3 BOX = vec3(7.0, 4.0, 7.0);

// Where a light stands and how strong it is; which way it shines and the cosine of its half angle (-1: every way).
uniform vec4 beam_at[LIGHTS];
uniform vec4 beam_to[LIGHTS];
uniform vec4 beam_colour[LIGHTS];
uniform float dustiness = 0.12;
uniform float clock = 0.0;
// Where dust begins to fall, and how long ago (below 0: nothing falls); its strength is in `fall_power`.
uniform vec4 falls[FALLS];
uniform float fall_power[FALLS];
// How many specks hang; those after them fall.
uniform int hanging = 220;
uniform int each_fall = 44;

varying flat vec3 tint;

float hash(float n) { return fract(sin(n * 91.3458 + 3.17) * 47453.5453); }

vec3 lit(vec3 at) {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < LIGHTS; i++) {
		if (beam_at[i].w <= 0.0) { continue; }
		vec3 way = at - beam_at[i].xyz;
		float d = max(length(way), 0.25);
		float inside = 1.0;
		if (beam_to[i].w > -1.0) {
			float c = dot(way / d, beam_to[i].xyz);
			// The hot core shows more dust than the pool round it.
			inside = smoothstep(beam_to[i].w, mix(beam_to[i].w, 1.0, 0.35), c) * (0.45 + 1.1 * smoothstep(0.97, 0.998, c));
		} else {
			inside = 0.5 * (1.0 - smoothstep(1.5, 4.0, d));
		}
		sum += beam_colour[i].rgb * inside * beam_at[i].w * pow(d, -0.5);
	}
	return sum;
}

void vertex() {
	float id = float(INSTANCE_ID);
	vec3 seed = vec3(hash(id), hash(id + 311.0), hash(id + 733.0));
	vec3 world;
	float bright;
	float size;
	if (INSTANCE_ID < hanging) {
		vec3 drift = vec3(sin(clock * 0.21 + seed.x * 6.28) * 0.35, -clock * (0.02 + 0.04 * seed.y), cos(clock * 0.17 + seed.z * 6.28) * 0.35);
		world = (fract(seed + (drift - CAMERA_POSITION_WORLD) / BOX) - 0.5) * BOX + CAMERA_POSITION_WORLD;
		vec3 edge = abs(world - CAMERA_POSITION_WORLD) / (BOX * 0.5);
		bright = dustiness * (0.45 + 0.9 * seed.y) * (1.0 - smoothstep(0.8, 1.0, max(edge.x, max(edge.y, edge.z))));
		size = 0.008 + 0.008 * seed.x;
	} else {
		int one = (INSTANCE_ID - hanging) / each_fall;
		vec4 from = falls[one];
		float t = from.w - seed.x * 0.6;
		// A thread, not a cloud: it leaves one crack, spreads a little and is gone in two seconds.
		float down = t < 0.0 ? 0.0 : 0.9 * t * t * (0.6 + 0.6 * seed.y) + 0.25 * t;
		vec2 aside = (vec2(seed.z, hash(id + 97.0)) - 0.5) * (0.10 + 0.32 * max(t, 0.0));
		world = from.xyz + vec3(aside.x, -down, aside.y);
		bright = t < 0.0 || from.w < 0.0 || t > 2.2 ? 0.0 : fall_power[one] * (1.0 - smoothstep(1.2, 2.2, t));
		size = 0.004 + 0.007 * seed.y * seed.x;
	}
	float far = length(world - CAMERA_POSITION_WORLD);
	size = max(size, far * 0.0046);
	tint = lit(world) * bright * smoothstep(0.25, 0.7, far);
	if (tint.r + tint.g + tint.b < 0.004) { size = 0.0; }
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz + vec3(VERTEX.xy * size, 0.0);
}

void fragment() {
	ALBEDO = tint;
}
