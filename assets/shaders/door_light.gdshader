shader_type spatial;
// Light that comes under a shut door (HisLight): a line at the threshold and a fan of it over the floor before it, with the
// shadows of the two legs that stand on the other side. Where each point of the floor gets its light from is reckoned back
// through the crack to the lamp behind, so the bars of the legs spread and turn as he moves.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;

uniform vec4 colour : source_color = vec4(1.0, 0.5, 0.2, 1.0);
uniform float power = 1.0;
// The crack: how wide the leaf is, and how far the fan reaches over the floor (metres).
uniform float width = 0.92;
uniform float reach = 0.9;
uniform bool fan = false;
// The lamp behind the leaf: along the leaf from its hinge, and how far behind it (metres).
uniform vec2 lamp = vec2(0.46, 1.2);
// Where the shadows of the legs cross the crack (from the hinge), and half their width; below -5 there is none.
uniform vec2 legs = vec2(-10.0);
uniform float leg_half = 0.085;

float bayer4(vec2 p) {
	int x = int(p.x) & 3; int y = int(p.y) & 3;
	int v = ((x ^ y) & 1) * 8 + (y & 1) * 4 + (((x ^ y) >> 1) & 1) * 2 + ((y >> 1) & 1);
	return (float(v) + 0.5) / 16.0 - 0.5;
}

float leg(float at, float middle, float soft) {
	return middle < -5.0 ? 0.0 : 1.0 - smoothstep(leg_half - soft * 0.5, leg_half + soft, abs(at - middle));
}

void fragment() {
	float x = UV.x * width;
	float y = fan ? UV.y * reach : 0.0;
	// Back through the crack towards the lamp.
	float crosses = fan ? lamp.x + (x - lamp.x) * lamp.y / (lamp.y + y) : x;
	float a = fan ? pow(1.0 - UV.y, 1.8) * 0.62 : 1.0;
	float soft = 0.02 + y * 0.09;
	a *= smoothstep(-soft, soft + 0.02, crosses) * (1.0 - smoothstep(width - 0.02 - soft, width + soft, crosses));
	a *= 1.0 - 0.94 * max(leg(crosses, legs.x, soft), leg(crosses, legs.y, soft));
	// Right before the lamp the crack is brightest.
	a *= 1.0 / (1.0 + 0.7 * pow((crosses - lamp.x) / max(lamp.y, 0.4), 2.0));
	a = floor(a * power * 10.0 + 0.5 + bayer4(FRAGCOORD.xy)) / 10.0;
	ALBEDO = colour.rgb * clamp(a, 0.0, 1.2);
}
