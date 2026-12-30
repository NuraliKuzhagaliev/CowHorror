shader_type canvas_item;
// One frame of a tape that is pulled off its reel (ScareKit.tear): bands of the picture slip aside and stay there; it does not
// move or flash while it is shown.

uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float grain = 0.0;

float hash(float at) {
	return fract(sin(at * 91.7 + grain * 13.1) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float band = floor(uv.y * 23.0 + hash(floor(uv.y * 5.0)) * 3.0);
	float slips = step(0.62, hash(band));
	float aside = (hash(band + 7.0) - 0.5) * 0.09 * slips;
	vec3 colour;
	colour.r = texture(screen, vec2(uv.x + aside + 0.004, uv.y)).r;
	colour.g = texture(screen, vec2(uv.x + aside, uv.y)).g;
	colour.b = texture(screen, vec2(uv.x + aside - 0.004, uv.y)).b;
	COLOR = vec4(colour * mix(1.0, 0.86, slips), 1.0);
}
