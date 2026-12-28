// Zorka's decay (game/monsters/zorka_combat.gd): the PS1 surface of psx_lit.gdshader (snapped vertices, affine
// nearest textures, per-pixel light) plus two things the stages need. `blend` spreads a second atlas over the first
// in torn blotches; `reveal` dissolves the surface in or out with a wet dark-red edge. Both use the same blotchy noise,
// fixed to the texture, so every peer sees the same tear at the same moment.

#include "res://assets/shaders/room_light.gdshaderinc"

global uniform vec2 psx_snap_grid;
global uniform float psx_affine_strength;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D albedo_tex_b : source_color, filter_nearest, repeat_enable;
uniform bool use_texture = false;
uniform float blend : hint_range(0.0, 1.0) = 0.0;
uniform float reveal : hint_range(0.0, 1.0) = 1.0;
uniform float alpha_cut : hint_range(0.0, 1.0) = 0.0;
uniform float roughness = 1.0;
uniform bool snap_vertices = true;
uniform vec3 edge_color : source_color = vec3(0.32, 0.02, 0.02);
uniform float edge_width = 0.08;
uniform vec3 emission_color : source_color = vec3(0.0);

varying vec2 uv_affine;
varying float clip_w;

float decay_hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

// Value noise on 4-texel blocks of a 256 atlas, two octaves: blotches that grow, not a uniform fade.
float decay_noise(vec2 uv) {
	vec2 p = uv * 24.0;
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(decay_hash(i), decay_hash(i + vec2(1.0, 0.0)), f.x);
	float b = mix(decay_hash(i + vec2(0.0, 1.0)), decay_hash(i + vec2(1.0, 1.0)), f.x);
	float coarse = mix(a, b, f.y);
	float fine = decay_hash(floor(uv * 64.0));
	return clamp(coarse * 0.8 + fine * 0.2, 0.0, 1.0);
}

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 placed = clip;
	if (snap_vertices && !IN_SHADOW_PASS && psx_snap_grid.x > 0.0 && clip.w > 0.1) {
		vec2 half_grid = psx_snap_grid * 0.5;
		vec2 ndc = clip.xy / clip.w;
		ndc = floor(ndc * half_grid + 0.5) / half_grid;
		placed = vec4(ndc * clip.w, clip.z, clip.w);
	}
	POSITION = placed;
	clip_w = max(clip.w, 0.0001);
	uv_affine = UV * clip_w;
}

void fragment() {
	vec2 uv = mix(UV, uv_affine / clip_w, psx_affine_strength);
	float n = decay_noise(UV);
	if (reveal < 0.999 && n > reveal) {
		discard;
	}
	vec4 texel = vec4(1.0);
	if (use_texture) {
		texel = texture(albedo_tex, uv);
		if (blend > 0.001) {
			vec4 second = texture(albedo_tex_b, uv);
			texel = n < blend ? second : texel;
		}
	}
	if (alpha_cut > 0.0 && texel.a < alpha_cut) {
		discard;
	}
	vec3 colour = albedo.rgb * texel.rgb;
	// The raw edge of a tear: where the noise is just under a threshold that is moving.
	float edge = 0.0;
	if (reveal < 0.999) {
		edge = max(edge, 1.0 - smoothstep(0.0, edge_width, reveal - n));
	}
	if (blend > 0.001 && blend < 0.999) {
		edge = max(edge, (1.0 - smoothstep(0.0, edge_width, abs(blend - n))) * 0.8);
	}
	colour = mix(colour, edge_color, edge);
	ALBEDO = colour;
	ROUGHNESS = mix(roughness, 0.35, edge);
	EMISSION = emission_color;
	AO = room_before(VERTEX, NORMAL, INV_VIEW_MATRIX).x;
	AO_LIGHT_AFFECT = 0.0;
}
