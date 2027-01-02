shader_type canvas_item;
// Blood that comes through paper (HudNotice, GoalHint, NotebookPanel): the picture is there from the start, but every column of
// it runs down at a speed of its own. `ran`: how much of it has come, 0..1.

uniform float ran : hint_range(0.0, 1.0) = 0.0;
// As a run from above (1), or everywhere at once out of the grain of the paper (0).
uniform float from_above : hint_range(0.0, 1.0) = 1.0;
// How wide a column and how high a step is, in pixels of the picture.
uniform float pixel = 3.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 cell = floor(UV / TEXTURE_PIXEL_SIZE / pixel);
	float slow = 0.35 + 0.65 * hash(vec2(cell.x, 4.0));
	float run = UV.y * slow + 0.02 * hash(cell);
	float grain = 0.55 * hash(cell) + 0.45 * hash(floor(cell / 4.0) + 7.0);
	float late = mix(grain, run, from_above);
	COLOR.a *= step(late, ran * 1.03 - 0.001);
}
