shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// What DoorMirror's camera sees behind the glass, the other way round, on dark glass that has not been washed.

uniform sampler2D view : source_color, filter_nearest, repeat_disable;
// So much of the artist's own glass, its dirt and the notice on it stays over the picture.
uniform float glass = 0.25;
uniform float gain = 1.0;
// Which part of the leaf's frame this pane is: x, y (from below), width, height.
instance uniform vec4 part = vec4(0.0, 0.0, 1.0, 1.0);

float hash(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 on_leaf = vec2(part.x + UV.x * part.z, part.y + (1.0 - UV.y) * part.w);
	vec3 seen = texture(view, vec2(1.0 - on_leaf.x, 1.0 - on_leaf.y)).rgb;
	float smear = 0.86 + 0.14 * hash(floor(on_leaf * vec2(34.0, 9.0)));
	ALPHA = 1.0 - glass;
	ALBEDO = seen * vec3(0.8, 0.95, 0.94) * gain * smear + vec3(0.004, 0.005, 0.007);
}
