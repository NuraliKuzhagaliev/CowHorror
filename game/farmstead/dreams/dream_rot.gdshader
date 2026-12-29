// The surfaces of a dream (after the artist's shader of map set v25). Two pictures, a clean one and a rotten one, and a mask
// that says which pixels have rotted: spots grow by whole pixels, nothing fades. `rot` belongs to each piece of the world
// (DreamWorld): behind the sleeper's back a wall jumps on at once.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D clean_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D rot_tex : source_color, filter_nearest_mipmap, repeat_enable;
// 256 pixels on 16 m, a piece of the world: no seams between pieces.
uniform sampler2D mask : filter_nearest, repeat_enable;
// Above 0: cut out by alpha (corn, grass).
uniform float cut = 0.0;
// Above 0: stalks grow thin so near to the eyes (metres).
uniform float near_fade = 0.0;
// How far the tops sway (metres).
uniform float sway = 0.0;
// The paintings under the bridge: when nearly all has rotted, the painted eyes shut in black one after another and open as
// living ones that follow the sleeper.
uniform bool has_eyes = false;
// R, G: the place inside an eye; B: how many pixels wide its cell is; A: there is an eye.
uniform sampler2D eye_map : filter_nearest, repeat_enable;
uniform sampler2D eye_atlas : source_color, filter_nearest;
uniform float eye_from = 0.6;
// Metres one painting covers (DreamBridge.PAINT_TILE).
const float TILE_METRES = 3.6;
instance uniform float rot : hint_range(0.0, 1.0) = 0.0;
varying vec3 place;
varying vec3 facing;
varying flat vec3 eyes_at;

void vertex() {
	place = VERTEX;
	facing = NORMAL;
	eyes_at = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	if (sway > 0.0) {
		float k = (1.0 - UV.y) * sway;
		float t = floor(TIME * 8.0) / 8.0;
		VERTEX.x += sin(t * 1.3 + place.x * 0.7 + place.z * 0.9) * k;
		VERTEX.z += cos(t * 1.1 + place.z * 0.8) * k * 0.7;
	}
}

float hash1(float x) { return fract(sin(x * 91.345) * 47453.5453); }

float bayer(vec2 p) {
	ivec2 q = ivec2(mod(p, 4.0));
	int m[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5};
	return (float(m[q.y * 4 + q.x]) + 0.5) / 16.0;
}

void fragment() {
	vec2 on_mask = abs(facing.y) > 0.6 ? place.xz : vec2(place.x + place.z, -place.y * 0.8);
	float m = texture(mask, on_mask / 16.0).r * 0.96 + 0.02;
	float gone = step(m, rot);
	// The fresh rim of a spot is darker.
	float rim = gone * step(rot - 0.035, m) * step(rot, 0.985);
	vec4 colour = mix(texture(clean_tex, UV), texture(rot_tex, UV), gone);
	if (cut > 0.0) {
		if (colour.a < cut) discard;
		if (near_fade > 0.0 && smoothstep(near_fade * 0.25, near_fade, length(VERTEX)) < bayer(FRAGCOORD.xy)) discard;
	}
	ALBEDO = colour.rgb * (1.0 - 0.55 * rim) * (1.0 - 0.12 * rot);
	ROUGHNESS = 1.0;
	if (has_eyes && rot > eye_from) {
		vec4 eye = texture(eye_map, UV);
		if (eye.a > 0.5) {
			// The width of its cell is also its number: each one opens at a moment of its own.
			float wide = eye.b * 255.0;
			float id = fract(wide * 0.618);
			float k = clamp((rot - eye_from - 0.24 * id) / 0.14, 0.0, 1.0);
			vec2 e = eye.rg;
			vec2 r = (e - 0.5) * 2.0;
			float shut = clamp(k / 0.35, 0.0, 1.0);
			float open = clamp((k - 0.3) / 0.7, 0.0, 1.0);
			if (dot(r, r) < 0.92 && m * 0.9 < shut) { ALBEDO *= 0.16; }
			// Which way the painting runs to the right.
			vec3 right = abs(facing.x) > 0.5 ? vec3(0.0, 0.0, -sign(facing.x)) : vec3(sign(facing.z), 0.0, 0.0);
			vec3 middle = place + right * (0.5 - e.x) * wide / 256.0 * TILE_METRES - vec3(0.0, (0.5 - e.y) * wide * 0.625 / 256.0 * TILE_METRES, 0.0);
			vec3 to = eyes_at - middle;
			float beat = floor(TIME * 7.0 + id * 13.0);
			float column = 3.0 + clamp(round(dot(to, right) / max(abs(dot(to, facing)), 0.3) * 1.8), -3.0, 3.0);
			if (hash1(floor(beat / 6.0) + id) > 0.84 && hash1(beat + id) > 0.4) { column = floor(hash1(beat * 1.7 + id) * 7.99); }
			float row = step(0.5, fract(TIME * 1.3 + id));
			vec4 seen = texture(eye_atlas, vec2((column + e.x) / 8.0, (row + e.y) / 2.0));
			if (seen.a > 0.5 && abs(r.y) < open * 1.2 * sqrt(max(0.0, 1.0 - r.x * r.x))) {
				ALBEDO = seen.rgb * 0.9;
				// The white of it is just seen in the dark, too.
				EMISSION = seen.rgb * 0.11;
			}
		}
	}
}
