shader_type canvas_item;
// The glass of Arman's camcorder behind the words of the menu: a tape that has been wet. Snow, a grey bar that climbs, and
// sometimes a tear. It changes only when `moment` does, a few times a second, and stays so dark that words keep their contrast.

uniform vec3 glass : source_color = vec3(0.025, 0.02, 0.026);
uniform vec2 pixels = vec2(248.0, 186.0);
uniform float moment = 0.0;
uniform float snow : hint_range(0.0, 1.0) = 1.0;

float hash(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 cell = floor(UV * pixels);
	float grain = hash(cell + mod(moment, 97.0) * 3.7);
	float line = hash(vec2(floor(cell.y / 2.0), mod(moment, 89.0)));
	float climbs = fract(UV.y + moment * 0.011);
	float bar = smoothstep(0.0, 0.05, climbs) * (1.0 - smoothstep(0.10, 0.22, climbs));
	float light = grain * 0.035 + step(0.992, grain) * 0.10 + step(0.985, line) * 0.05 + bar * (0.02 + grain * 0.03);
	// Darker towards the edges of the glass, as if the lamp behind it were dying.
	float edge = length((UV - vec2(0.5)) * vec2(1.0, 0.9));
	COLOR = vec4(glass * (1.15 - edge * 0.9) + vec3(0.95, 0.82, 0.78) * light * snow, 1.0);
}
