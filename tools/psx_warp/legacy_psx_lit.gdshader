shader_type spatial;
// Copy of assets/shaders/psx_lit.gdshader before fix/psx-warp, for before/after captures only.
render_mode specular_disabled;
// The PS1 look for solid surfaces (docs/ART_AUDIO.md section 2): vertices snap to a coarse grid,
// textures warp affinely (flat across a triangle) and are filtered with nearest. Lighting stays per
// pixel, so the flashlight and its shadows still work. The two global parameters come from the
// Settings autoload and the settings menu.

global uniform vec2 psx_snap_grid;
global uniform float psx_affine_strength;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_enable;
uniform bool use_texture = false;
uniform bool use_vertex_color = false;
uniform vec2 uv_scale = vec2(1.0);
uniform float roughness = 1.0;
// Large faces (walls, floors) are not snapped: their corners would drag across the screen.
uniform bool snap_vertices = true;

varying vec2 uv_affine;
varying float clip_w;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	// POSITION must always be written once it is used, or the vertex lands at the origin.
	vec4 placed = clip;
	if (snap_vertices && !IN_SHADOW_PASS && psx_snap_grid.x > 0.0 && clip.w > 0.1) {
		vec2 half_grid = psx_snap_grid * 0.5;
		vec2 ndc = clip.xy / clip.w;
		ndc = floor(ndc * half_grid + 0.5) / half_grid;
		placed = vec4(ndc * clip.w, clip.z, clip.w);
	}
	POSITION = placed;
	clip_w = max(clip.w, 0.0001);
	uv_affine = UV * uv_scale * clip_w;
}

void fragment() {
	vec2 flat_uv = uv_affine / clip_w;
	vec2 uv = mix(UV * uv_scale, flat_uv, psx_affine_strength);
	vec3 colour = albedo.rgb;
	if (use_texture) {
		colour *= texture(albedo_tex, uv).rgb;
	}
	if (use_vertex_color) {
		colour *= COLOR.rgb;
	}
	ALBEDO = colour;
	ROUGHNESS = roughness;
}
