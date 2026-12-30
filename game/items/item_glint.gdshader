shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The glint of a lost thing in the beam of a torch (ItemGlint): a spark of whole pixels, taller than wide, as big in the
// picture from far as from near, that flares and is gone. It stands on the thing and hides behind whatever hides the thing.

uniform vec3 colour : source_color = vec3(1.0, 0.95, 0.8);
// 0 dark, 1 at its brightest.
uniform float flare : hint_range(0.0, 1.0) = 0.0;
// It is so many of these across; one is a pixel of a picture 360 high.
const float ACROSS = 9.0;
const float LINES = 360.0;
// So far (metres) towards the eye, or the thing it stands on would cover half of it.
const float FORWARD = 0.09;

void vertex() {
	vec4 view = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	view.xyz *= max(1.0 - FORWARD / max(length(view.xyz), 0.01), 0.1);
	vec4 clip = PROJECTION_MATRIX * view;
	float dot_size = max(round(VIEWPORT_SIZE.y / LINES), 1.0);
	// On whole pixels, or the thin arms would come and go as one walks.
	vec2 place = (floor((clip.xy / clip.w * 0.5 + 0.5) * VIEWPORT_SIZE) + 0.5) / VIEWPORT_SIZE * 2.0 - 1.0;
	clip.xy = (place + VERTEX.xy * ACROSS * dot_size * 2.0 / VIEWPORT_SIZE) * clip.w;
	POSITION = clip;
}

void fragment() {
	vec2 cell = abs(floor(UV * ACROSS) - floor(ACROSS * 0.5));
	// The arms grow with the flare. Even ones would look like the sign in the middle of the screen of a shooting game.
	float light = 0.0;
	if (cell.x + cell.y < 0.5) {
		light = 1.0;
	} else if (cell.x < 0.5 && cell.y <= 1.0 + 3.0 * flare) {
		light = 0.95 - 0.2 * cell.y;
	} else if (cell.y < 0.5 && cell.x <= 2.0 * flare) {
		light = 0.75 - 0.25 * cell.x;
	} else if (cell.x < 1.5 && cell.y < 1.5) {
		light = 0.22 * flare;
	}
	ALBEDO = colour * light * smoothstep(0.0, 0.35, flare);
}
