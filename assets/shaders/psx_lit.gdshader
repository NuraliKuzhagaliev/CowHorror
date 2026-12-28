shader_type spatial;
render_mode specular_disabled;
// The PS1 look for solid surfaces (docs/ART_AUDIO.md section 2): vertices snap to a coarse grid,
// textures warp affinely (flat across a triangle) and are filtered with nearest. Lighting stays per
// pixel, so the flashlight and its shadows still work. The global parameters come from the
// Settings autoload ("PS1 effect" in the settings menu; values in PsxMaterial.globals_for).
//
// Both effects are kept small on purpose. Close to the camera they fade out completely, because a
// triangle that reaches from the player's feet to far away is where the PS1 tricks smear the most
// (the ground "crawling" toward the player, graffiti sliding over a pillar). The texture warp is
// also capped to a pixel or a few of the low-res picture, so a long polygon wobbles a little
// instead of stretching.

#include "res://assets/shaders/room_light.gdshaderinc"

// Snap grid in screen cells (0 = off) and how much of the snap is applied (0..1).
global uniform vec2 psx_snap_grid;
global uniform float psx_jitter_strength;
// Distance in metres where vertex snapping starts (x) and reaches its full strength (y).
global uniform vec2 psx_snap_fade;
// Share of the affine warp (0..1), its cap in screen pixels, and its fade-in distance in metres.
global uniform float psx_affine_strength;
global uniform float psx_affine_pixels;
global uniform vec2 psx_affine_fade;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_enable;
uniform bool use_texture = false;
uniform bool use_vertex_color = false;
uniform vec2 uv_scale = vec2(1.0);
uniform float roughness = 1.0;
// Large faces (walls, floors) are not snapped: their corners would drag across the screen.
uniform bool snap_vertices = true;
// Large faces warp less (PsxMaterial sets this): their triangles are long, so the warp is big.
uniform float affine_scale : hint_range(0.0, 1.0) = 1.0;

varying vec2 uv_affine;
varying float clip_w;
varying float room_number;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	// POSITION must always be written once it is used, or the vertex lands at the origin.
	vec4 placed = clip;
	float snap = psx_jitter_strength * smoothstep(psx_snap_fade.x, psx_snap_fade.y, clip.w);
	if (snap_vertices && !IN_SHADOW_PASS && psx_snap_grid.x > 0.0 && snap > 0.0 && clip.w > 0.1) {
		vec2 half_grid = psx_snap_grid * 0.5;
		vec2 ndc = clip.xy / clip.w;
		vec2 snapped = floor(ndc * half_grid + 0.5) / half_grid;
		placed = vec4(mix(ndc, snapped, snap) * clip.w, clip.z, clip.w);
	}
	POSITION = placed;
	clip_w = max(clip.w, 0.0001);
	uv_affine = UV * uv_scale * clip_w;
}

void fragment() {
	vec2 uv = UV * uv_scale;
	vec3 colour = albedo.rgb;
	if (use_texture) {
		// A branch every pixel takes the same way (a global), so derivatives inside it are defined.
		if (psx_affine_strength > 0.0) {
			// How texels map to screen pixels here (outside the next branch: derivatives need
			// every pixel of the quad).
			vec2 texels = vec2(textureSize(albedo_tex, 0));
			mat2 texels_per_pixel = mat2(dFdx(uv * texels), dFdy(uv * texels));
			float area = determinant(texels_per_pixel);
			float amount = psx_affine_strength * smoothstep(psx_affine_fade.x, psx_affine_fade.y, -VERTEX.z);
			if (amount > 0.0 && abs(area) > 1e-6) {
				// The warp turned into screen pixels and capped there, so a long triangle wobbles
				// by a pixel or two instead of stretching its texture. affine_scale shrinks the cap
				// too: on large faces the raw warp is always over the cap.
				vec2 warp = (uv_affine / clip_w - uv) * texels;
				vec2 pixels = inverse(texels_per_pixel) * warp * amount * affine_scale;
				float cap = psx_affine_pixels * affine_scale;
				pixels *= min(1.0, cap / max(length(pixels), 0.0001));
				uv += texels_per_pixel * pixels / texels;
			}
		}
		colour *= texture(albedo_tex, uv).rgb;
	}
	if (use_vertex_color) {
		colour *= COLOR.rgb;
	}
	ALBEDO = colour;
	ROUGHNESS = roughness;
	vec2 room = room_before(VERTEX, NORMAL, INV_VIEW_MATRIX);
	AO = room.x;
	AO_LIGHT_AFFECT = 0.0;
	room_number = room.y;
}

// Plain Lambert. A lamp that hangs in a room lights nothing outside its walls, shadows or not: which room is its own it
// tells by its highlight, which this look has no use for (RoomLight.mark; the shader gets twice that number).
void light() {
	float only = floor(SPECULAR_AMOUNT * 50.0 + 0.5);
	// The last number is that of the open air.
	bool is_kept_out = only >= 1.0 && only <= 24.0 && abs((only > 23.5 ? 0.0 : only) - room_number) > 0.5;
	if (!is_kept_out) {
		DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
	}
}
