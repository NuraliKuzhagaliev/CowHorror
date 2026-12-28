shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Leaves, stalks and reeds that move in the wind: the plant bends downwind in slow waves that travel across the
// field, and its tip flutters a little. The bend grows with the height above the plant's own base, so the roots
// stay put. Texture, alpha cut and nearest filtering are those of the plain alpha-cut material it replaces
// (WindSway builds it). The wind itself is two global parameters set by WindDriver every frame.

#include "res://assets/shaders/room_light.gdshaderinc"

global uniform float wind_strength;
global uniform vec2 wind_dir;
// How far the waves have travelled (the wind's speed summed over time, WindField): TIME * wind_strength would jump.
global uniform float wind_travel;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_enable;
uniform vec2 uv_scale = vec2(1.0);
uniform float alpha_cut = 0.5;
uniform bool use_vertex_color = false;
// How far the top of the plant leans at full wind, in metres, and the share of fast flutter on top of the lean.
uniform float sway = 0.1;
uniform float flutter = 0.35;
// Stalks that close to the eye dither away: gone below x metres, whole above y (0 = off).
uniform vec2 fade_range = vec2(0.0);
// What pushes the stalks apart and down where it runs (WindSway.bend): the world position and its reach in metres.
uniform vec4 pushed_by = vec4(0.0, -1000.0, 0.0, 0.0);
// The way it came (WindSway.wake): x and z in the world, how much is left of it, its reach in metres.
uniform bool has_wake = false;
uniform vec4 wake[6];
// Per mesh: the lowest point of the mesh and its height, in its own space (set as instance parameters).
instance uniform float base_y = 0.0;
instance uniform float height = 1.0;

// What a card's light depends on: its own side, the sky above, the eye (shares).
const float CARD_SHARE = 0.35;
const float UP_SHARE = 0.7;
const float EYE_SHARE = 0.35;

void vertex() {
	float rise = clamp((VERTEX.y - base_y) / max(height, 0.05), 0.0, 1.0);
	float weight = rise * rise;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 dir = normalize(wind_dir + vec2(0.0001, 0.0));
	float travel = dot(world.xz, dir) * 0.11 - wind_travel;
	float wave = 0.6 * sin(travel) + 0.4 * sin(travel * 2.3 + 1.3);
	float lean = (0.55 + 0.45 * wave) * wind_strength;
	float flick = sin(TIME * 6.5 + world.x * 1.7 + world.z * 2.3) * flutter * wind_strength;
	vec3 push = vec3(dir.x, 0.0, dir.y) * lean + vec3(-dir.y, 0.0, dir.x) * flick * 0.5;
	vec3 shift = push * sway * weight;
	vec2 away = world.xz - pushed_by.xz;
	float near = 1.0 - clamp(length(away) / max(pushed_by.w, 0.01), 0.0, 1.0);
	near *= near * step(abs(world.y - pushed_by.y), 8.0) * step(0.02, pushed_by.w);
	shift += vec3(normalize(away + vec2(0.0001)) * 1.5, -1.1).xzy * near * weight;
	if (has_wake) {
		for (int i = 0; i < 6; i++) {
			vec2 off = world.xz - wake[i].xy;
			float still = (1.0 - clamp(length(off) / max(wake[i].w, 0.01), 0.0, 1.0)) * wake[i].z;
			shift += vec3(normalize(off + vec2(0.0001)) * 0.8, -0.55).xzy * still * weight;
			// The tops go on shaking for a while.
			shift += vec3(sin(TIME * 31.0 + world.z * 5.0), 0.0, cos(TIME * 27.0 + world.x * 5.0)) * 0.11 * still * weight;
		}
	}
	// Back into the mesh's own space (the holder may be turned and scaled).
	VERTEX += inverse(mat3(MODEL_MATRIX)) * shift;
}

void fragment() {
	vec4 texel = texture(albedo_tex, UV * uv_scale);
	vec3 colour = albedo.rgb * texel.rgb;
	if (use_vertex_color) {
		colour *= COLOR.rgb;
	}
	if (fade_range.y > 0.0) {
		float gone = smoothstep(fade_range.x, fade_range.y, length(VERTEX));
		float noise = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (gone < noise) {
			discard;
		}
	}
	ALBEDO = colour;
	ALPHA = texel.a * albedo.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	ROUGHNESS = 1.0;
	// The engine has already turned the normal of a back face towards the eye (cull_disabled): turning it once more lit
	// half of the cards from behind, black in a torch's beam next to burning ones. Leaning every card's normal up and
	// towards the eye lights the crossed cards of one tuft nearly alike.
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	NORMAL = normalize(NORMAL * CARD_SHARE + up * UP_SHARE + VIEW * EYE_SHARE);
	AO = room_before(VERTEX, vec3(0.0), INV_VIEW_MATRIX).x;
	AO_LIGHT_AFFECT = 0.0;
}
