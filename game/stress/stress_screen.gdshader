shader_type canvas_item;
// Stress on the screen (StressFx): a haze in the eyes from 30 %, double vision and a pulse at the edges from 70 %.
// Drawn over the world picture and under the HUD; reads the picture that is already on screen.

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
// 0..1: soft blur and a little loss of colour.
uniform float haze : hint_range(0.0, 1.0) = 0.0;
// 0..1: a ghost copy of the picture drifts aside.
uniform float double_vision : hint_range(0.0, 1.0) = 0.0;
// Ghost distance at full double vision, as a share of the picture's width (26 pixels of 1920).
uniform float ghost_share = 0.0135;
// 0..1: the dark red throb at the edges, already shaped by the heartbeat.
uniform float pulse : hint_range(0.0, 1.0) = 0.0;
uniform float clock = 0.0;

// The blur is written for a picture this wide: a smaller window must not look foggier than a big one.
const float MADE_FOR_WIDTH = 1920.0;

vec3 picture(vec2 uv, float blur) {
	return textureLod(screen, uv, blur).rgb;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	// It comes on slowly (at the first third of the bar nothing, then a veil); never so deep that the room cannot be read.
	float blur = haze * 0.75 + smoothstep(0.0, 0.3, haze) * 0.45;
	blur = max(blur + log2(1.0 / (SCREEN_PIXEL_SIZE.x * MADE_FOR_WIDTH)), 0.0);
	vec3 colour = picture(uv, blur);
	if (double_vision > 0.001) {
		vec2 drift = vec2(sin(clock * 0.9), cos(clock * 0.7) * 0.35) * ghost_share * double_vision * vec2(1.0, SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x);
		vec3 ghost = picture(uv + drift, blur);
		colour = mix(colour, ghost, 0.5 * double_vision);
	}
	float grey = dot(colour, vec3(0.299, 0.587, 0.114));
	colour = mix(colour, vec3(grey), haze * 0.45);
	float edge = smoothstep(0.28, 0.75, distance(uv, vec2(0.5)));
	colour = mix(colour, vec3(0.36, 0.0, 0.02), clamp(edge * pulse * 1.1, 0.0, 0.85));
	colour *= 1.0 - edge * haze * 0.25;
	COLOR = vec4(colour, 1.0);
}
