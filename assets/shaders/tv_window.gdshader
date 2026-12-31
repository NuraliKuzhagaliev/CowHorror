// Light behind a window, seen from the street (TownLife): a lamp, or a television in a dark room, blue and bright and dim
// with the picture. They all watch the same programme, so they all change together. No light is cast by it.
// INSTANCE_CUSTOM: how bright, which curtain, 1 for a television.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

varying flat vec4 own;
varying flat vec3 colour;

float dice(float n) {
	return fract(sin(n * 91.3458) * 47453.5453);
}

void vertex() {
	own = INSTANCE_CUSTOM;
	// A cut of the picture every second or two, a flutter inside a shot.
	float shot = floor(TIME * 0.8) + floor(TIME * 1.9 + 0.4) * 0.37;
	float flutter = 0.12 * sin(TIME * 13.0) * sin(TIME * 4.7);
	float bright = clamp(0.3 + 0.7 * dice(shot) + flutter, 0.12, 1.0);
	vec3 set = mix(vec3(0.12, 0.3, 0.75), vec3(0.45, 0.68, 0.9), dice(shot + 3.1)) * bright * 1.25;
	vec3 lamp = mix(vec3(0.95, 0.62, 0.25), vec3(0.98, 0.8, 0.48), own.y) * mix(0.6, 0.95, own.x);
	colour = mix(lamp, set, own.z);
}

void fragment() {
	// The curtains at both sides, the bar in the middle; a television is brightest low down, where it stands.
	float side = abs(UV.x - 0.5) * 2.0;
	float curtain = mix(1.0, 0.45, step(mix(0.45, 0.95, own.y), side));
	float bar = step(0.05, side);
	float where = own.z > 0.5 ? 1.0 - 0.5 * smoothstep(0.1, 0.9, distance(UV, vec2(mix(0.25, 0.75, own.y), 0.85))) : 1.0 - 0.25 * UV.y;
	ALBEDO = colour * where * curtain * bar + vec3(0.03, 0.035, 0.05);
}
