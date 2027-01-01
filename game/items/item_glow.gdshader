shader_type spatial;
render_mode blend_add, unshaded, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
// The barely visible warm rim of a thing that can be taken (after the artist's item_glow, v15): an overlay over the
// item's own material. The vertices snap to the same grid as psx_lit, or the rim would swim over the model.

global uniform vec2 psx_snap_grid;
global uniform float psx_jitter_strength;
global uniform vec2 psx_snap_fade;

uniform vec3 glow_colour : source_color = vec3(1.0, 0.86, 0.58);
uniform float strength : hint_range(0.0, 2.0) = 0.2;
// Full strength up to x metres, nothing from y on.
uniform vec2 reach = vec2(1.5, 7.0);
// 1 while the crosshair is on it.
// A place of its own among the values of one mesh: counted by order it would share the first with whatever the thing under it has there
// (the angle of view of what was held, HeldLook), and one would be read as the other.
instance uniform float focus : hint_range(0.0, 1.0), instance_index(12) = 0.0;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX + NORMAL * 0.0012, 1.0);
	vec4 placed = clip;
	float snap = psx_jitter_strength * smoothstep(psx_snap_fade.x, psx_snap_fade.y, clip.w);
	if (psx_snap_grid.x > 0.0 && snap > 0.0 && clip.w > 0.1) {
		vec2 half_grid = psx_snap_grid * 0.5;
		vec2 ndc = clip.xy / clip.w;
		placed.xy = mix(ndc, floor(ndc * half_grid + 0.5) / half_grid, snap) * clip.w;
	}
	POSITION = placed;
}

void fragment() {
	float near = 1.0 - smoothstep(reach.x, reach.y, length(VERTEX));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	float pulse = 0.72 + 0.28 * sin(TIME * 2.1);
	float glow = strength * (0.28 + rim) * pulse + focus * (0.10 + rim * 0.5);
	ALBEDO = glow_colour * glow * near;
}
