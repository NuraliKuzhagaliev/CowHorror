shader_type canvas_item;
// The last step of the PS1 look: colours squeezed to 5 bits per channel with an ordered (Bayer)
// dither so gradients turn into fine patterns, and a soft dark vignette. Both are switched by
// the global parameters the Settings autoload keeps (settings menu: dither, vignette).

global uniform float psx_dither;
global uniform float psx_vignette;

uniform float levels = 32.0;
// Colour grade: less colour, cold shadows, a sickly warm in the lights. 0 turns it off.
uniform float grade : hint_range(0.0, 1.0) = 0.55;

const mat4 BAYER = mat4(
	vec4(0.0, 8.0, 2.0, 10.0),
	vec4(12.0, 4.0, 14.0, 6.0),
	vec4(3.0, 11.0, 1.0, 9.0),
	vec4(15.0, 7.0, 13.0, 5.0)
);

void fragment() {
	vec3 colour = texture(TEXTURE, UV).rgb;
	if (psx_dither > 0.5) {
		ivec2 cell = ivec2(UV / TEXTURE_PIXEL_SIZE) % 4;
		float threshold = BAYER[cell.x][cell.y] / 16.0 - 0.5;
		colour = floor(colour * (levels - 1.0) + 0.5 + threshold * 0.9) / (levels - 1.0);
	}
	float luma = dot(colour, vec3(0.299, 0.587, 0.114));
	vec3 graded = mix(vec3(luma), colour, 0.75);
	graded *= mix(vec3(0.9, 1.0, 1.07), vec3(1.06, 1.02, 0.92), smoothstep(0.15, 0.85, luma));
	colour = mix(colour, graded, grade);
	vec2 centred = UV - vec2(0.5);
	float edge = smoothstep(0.25, 0.75, length(centred * vec2(1.0, 0.9)) * 1.25);
	colour *= 1.0 - psx_vignette * edge * 1.6;
	COLOR = vec4(colour, 1.0);
}
