// A black silhouette in a dream: a plain person without a face. When nearly all has rotted, eyes open in the black of the head
// itself: nothing hangs before it (after the artist's shader of map set v25). Both eyes show the same picture, unmirrored, so
// they always look the same way.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

// 6 x 6 pictures of 64 x 40 pixels; the first one looks straight on.
uniform sampler2D frames : source_color, filter_nearest;
uniform float open : hint_range(0.0, 1.0) = 0.0;
uniform bool is_restless = false;
uniform float seed = 0.0;
// From the head as it is held now to the head as it was drawn, and the point between the eyes there. The face looks to +Z.
uniform mat4 to_rest = mat4(1.0);
uniform vec3 between = vec3(0.0, 1.6, 0.0);
// Half the way from eye to eye, and the width of one (metres).
uniform float apart = 0.034;
uniform float width = 0.062;
varying vec3 place;
varying float ahead;
varying flat float grown;

void vertex() {
	place = (to_rest * vec4(VERTEX, 1.0)).xyz - between;
	ahead = (mat3(to_rest) * NORMAL).z;
	// From far a little larger: or nothing is left of an eye but a pixel.
	grown = clamp(distance(CAMERA_POSITION_WORLD, (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz) / 3.2, 1.0, 1.6);
}

void fragment() {
	ALBEDO = vec3(0.0);
	if (open > 0.01 && ahead > 0.05 && abs(place.y) < 0.12) {
		vec2 size = vec2(width, width * 0.625) * grown;
		// 0.41: the middle of the pupil in the picture.
		vec2 q = vec2(place.x - sign(place.x) * apart * grown, -place.y) / size + vec2(0.41, 0.5);
		vec2 r = (q - vec2(0.41, 0.5)) * vec2(2.2, 2.0);
		if (q.x > 0.0 && q.x < 1.0 && q.y > 0.0 && q.y < 1.0 && abs(r.y) < open * 1.25 * sqrt(max(0.0, 1.0 - r.x * r.x * 0.6))) {
			float f = is_restless ? floor(mod(TIME * 10.0 + seed * 7.0, 36.0)) : 0.0;
			vec2 cell = vec2(mod(f, 6.0), floor(f / 6.0));
			// Far off the mean of what falls into one pixel: or the eye flickers and is lost.
			vec2 foot = fwidth(place.xy) / size;
			float far = smoothstep(2.0 / 64.0, 8.0 / 64.0, foot.x);
			vec3 c = vec3(0.0);
			for (int i = 0; i < 9; i++) {
				vec2 o = (vec2(float(i % 3), float(i / 3)) - 1.0) * 0.33 * foot * step(0.001, far);
				c += textureLod(frames, (cell + clamp((floor((q + o) * vec2(64.0, 40.0)) + 0.5) / vec2(64.0, 40.0), 0.0, 0.99)) / 6.0, 0.0).rgb;
			}
			ALBEDO = min(c / 9.0 * mix(0.6, 1.0, open) * (1.0 + far * 1.2), vec3(1.0));
		}
	}
}
