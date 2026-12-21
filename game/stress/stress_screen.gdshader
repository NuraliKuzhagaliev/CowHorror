shader_type canvas_item;
// Stress on the screen (StressFx): a haze in the eyes from 30 %, double vision and a pulse at the edges from 70 %.
// Drawn over the world picture and under the HUD; reads the picture that is already on screen.

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
// 0..1: soft blur and a little loss of colour.
uniform float haze : hint_range(0.0, 1.0) = 0.0;
// 0..1: a ghost copy of the picture drifts aside.
uniform float double_vision : hint_range(0.0, 1.0) = 0.0;
// Ghost distance in pixels at full double vision.
uniform float ghost_pixels = 26.0;
// 0..1: the dark red throb at the edges, already shaped by the heartbeat.
uniform float pulse : hint_range(0.0, 1.0) = 0.0;
uniform float clock = 0.0;

vec3 picture(vec2 uv, float blur) {
	return textureLod(screen, uv, blur).rgb;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	// A soft haze at once, deeper with panic; never so deep that the room cannot be read.
	float blur = min(haze * 6.0, 1.0) * 0.45 + haze * 0.75;
	vec3 colour = picture(uv, blur);
	if (double_vision > 0.001) {
		vec2 drift = vec2(sin(clock * 0.9), cos(clock * 0.7) * 0.35) * ghost_pixels * double_vision * SCREEN_PIXEL_SIZE;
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
