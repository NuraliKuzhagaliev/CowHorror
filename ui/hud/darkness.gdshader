shader_type canvas_item;
// Darkens the screen edges when the player is out of breath.

uniform float strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float edge = smoothstep(0.25, 0.75, distance(UV, vec2(0.5)));
	COLOR = vec4(0.0, 0.0, 0.0, edge * strength);
}
