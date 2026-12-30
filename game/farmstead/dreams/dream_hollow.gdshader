// Somebody one knows, or a stranger, whose face is only holes: grey skin that has a little light of its own, black sockets with
// a point of light deep inside, a black mouth that opens far too wide. The holes are placed in the head as it was drawn, like
// the eyes of the silhouettes (dream_silhouette.gdshader), and go with it.
shader_type spatial;
render_mode specular_disabled, cull_back, shadows_disabled;

uniform sampler2D skin : source_color, filter_nearest, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
// How wide the mouth is open, and how much light the face has of its own.
uniform float gape : hint_range(0.0, 1.0) = 0.4;
uniform float glow : hint_range(0.0, 2.0) = 0.5;
// 0: they still look like themselves, 1: drained, and the holes are there.
uniform float drained : hint_range(0.0, 1.0) = 1.0;
// How much of its colour is left when it is drained: little in a skin, nearly all in sackcloth.
uniform float colour_left : hint_range(0.0, 1.0) = 0.22;
uniform mat4 to_rest = mat4(1.0);
uniform vec3 between = vec3(0.0, 1.6, 0.0);
varying vec3 place;
varying float ahead;

void vertex() {
	place = (to_rest * vec4(VERTEX, 1.0)).xyz - between;
	ahead = (mat3(to_rest) * NORMAL).z;
}

// Below 1 inside an ellipse with a torn edge.
float hole(vec2 at, vec2 size) {
	float turn = atan(at.y, at.x);
	return length(at / size) * (1.0 + 0.1 * sin(turn * 5.0 + 1.0) + 0.07 * sin(turn * 11.0));
}

void fragment() {
	vec3 c = texture(skin, UV).rgb * tint;
	float grey = dot(c, vec3(0.3, 0.5, 0.2));
	// Drained: hardly a colour left.
	c = mix(c, mix(vec3(grey), c, colour_left) * vec3(0.92, 0.96, 0.9), drained);
	float head = smoothstep(0.34, 0.22, length(place * vec3(1.0, 0.8, 0.8)));
	float dark = 1.0;
	vec3 point = vec3(0.0);
	if (drained > 0.5 && head > 0.0 && ahead > -0.25 && place.z > -0.09) {
		// In squares, like the pictures of the PS1.
		vec2 p = (floor(place.xy * 260.0) + 0.5) / 260.0;
		vec2 eye = vec2(abs(p.x) - 0.037, p.y + 0.004);
		float sockets = hole(eye, vec2(0.031, 0.036 + 0.008 * gape));
		float high = mix(0.006, 0.075, gape);
		float mouth = hole(p - vec2(0.0, -0.082 - high * 0.55), vec2(mix(0.03, 0.036, gape), high));
		float nearest = min(sockets, mouth);
		dark = smoothstep(0.82, 1.55, nearest);
		// Skin pulled grey towards the holes.
		c = mix(c, mix(vec3(grey * 1.5 + 0.12) * vec3(0.95, 0.98, 0.9), c, colour_left), 0.55 * head);
		point = vec3(0.9, 0.95, 1.0) * step(length(eye - vec2(0.0, 0.002)), 0.0042) * step(0.01, glow);
	}
	ALBEDO = c * dark;
	ROUGHNESS = 1.0;
	EMISSION = c * dark * glow * mix(0.12, 1.0, head) + point;
}
