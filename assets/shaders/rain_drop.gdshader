shader_type spatial;
// A drop of rain (after the artist's of map set v25). On screen it is always thin, about two pixels of the 360 lines, even
// before the nose: its width is reckoned from how far it is. Nearer than a metre there is none at all: one drop there
// covered half the picture with a grey stripe. Hang it on a quad that stands along its flight (Storm).
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 tint : source_color = vec4(0.62, 0.69, 0.78, 0.3);
// Nothing nearer than this (metres), the whole of it so much further.
uniform float near_cut = 1.1;
uniform float near_fade = 1.4;
// How wide in pixels of a picture of 360 lines; the far ones half of it.
uniform float thick = 2.3;
varying flat float shown;

void vertex() {
	vec3 middle = MODEL_MATRIX[3].xyz;
	vec3 along = MODEL_MATRIX[1].xyz;
	vec3 to_eye = CAMERA_POSITION_WORLD - middle;
	float far = length(to_eye);
	vec3 aside = normalize(cross(normalize(along), to_eye / max(far, 0.001)));
	float share = max(thick / 360.0 * mix(1.0, 0.5, smoothstep(2.5, 11.0, far)), 1.25 / VIEWPORT_SIZE.y);
	float width = clamp(2.0 * far * share / PROJECTION_MATRIX[1][1], 0.007, 0.14);
	vec3 at = middle + aside * sign(VERTEX.x) * width * 0.5 + along * VERTEX.y;
	shown = smoothstep(near_cut, near_cut + near_fade, far);
	if (far < near_cut) {
		at = middle;
	}
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(at, 1.0));
}

void fragment() {
	ALBEDO = tint.rgb;
	ALPHA = tint.a * shown * COLOR.a;
}
