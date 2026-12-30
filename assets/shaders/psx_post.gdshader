shader_type canvas_item;
// The last step of the PS1 look: the player's own brightness, the colour grade, a soft dark vignette, and at the very end
// colours squeezed to 32 steps per channel with an ordered (Bayer) dither so gradients turn into fine patterns. The steps
// lie on a curve: this game is played in the dark, and there they are half as wide as in the light. Switched by the global
// parameters the Settings autoload keeps (settings menu: brightness, dither, vignette).

global uniform float psx_dither;
global uniform float psx_vignette;
global uniform float psx_gamma;

uniform float levels = 32.0;
// The pattern in pixels of the screen, not of the picture: the smooth picture (WorldPicture) is not stretched in whole
// steps, and there a pattern of its own pixels turns into stripes and darkens it.
uniform bool dither_by_screen = false;
// Colour grade: less colour, cold shadows, a sickly warm in the lights. 0 turns it off.
uniform float grade : hint_range(0.0, 1.0) = 0.55;

const mat4 BAYER = mat4(
	vec4(0.0, 8.0, 2.0, 10.0),
	vec4(12.0, 4.0, 14.0, 6.0),
	vec4(3.0, 11.0, 1.0, 9.0),
	vec4(15.0, 7.0, 13.0, 5.0)
);

// Where the steps are fine and where they are wide (1 would be all alike).
const float STEP_CURVE = 0.7;

void fragment() {
	vec3 colour = texture(TEXTURE, UV).rgb;
	colour = pow(colour, vec3(1.0 / max(psx_gamma, 0.5)));
	float luma = dot(colour, vec3(0.299, 0.587, 0.114));
	vec3 graded = mix(vec3(luma), colour, 0.75);
	graded *= mix(vec3(0.9, 1.0, 1.07), vec3(1.06, 1.02, 0.92), smoothstep(0.15, 0.85, luma));
	colour = mix(colour, graded, grade);
	// From the top and the corners: the ground before the feet keeps its light.
	vec2 centred = UV - vec2(0.5, 0.64);
	float edge = smoothstep(0.30, 0.80, length(centred * vec2(1.0, 0.95)) * 1.15);
	colour *= 1.0 - psx_vignette * edge * 1.4;
	if (psx_dither > 0.5) {
		ivec2 cell = ivec2(dither_by_screen ? FRAGCOORD.xy : UV / TEXTURE_PIXEL_SIZE) % 4;
		float threshold = BAYER[cell.x][cell.y] / 16.0 - 0.5;
		vec3 curved = pow(max(colour, vec3(0.0)), vec3(STEP_CURVE)) * (levels - 1.0);
		colour = pow(max(floor(curved + 0.5 + threshold * 0.9), vec3(0.0)) / (levels - 1.0), vec3(1.0 / STEP_CURVE));
	}
	COLOR = vec4(colour, 1.0);
}
