shader_type canvas_item;
// What Arman's camcorder makes of the light that comes through its lens, over the whole picture of TapeLens: by day a little
// paler; with its lamp bright faces and a dark edge where the light ends; with NightShot green, and everything readable. The dark
// parts are lifted and the bright ones held, as the gain of a camcorder does it. No noise here: that is the tape's (ArmanTapeView).

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;
uniform float gain = 1.0;
uniform float colour : hint_range(0.0, 1.0) = 0.8;
uniform float night : hint_range(0.0, 1.0) = 0.0; // the green of NightShot
uniform float corners : hint_range(0.0, 1.0) = 0.0; // how far the light falls off to the edge of the picture

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	vec2 q = SCREEN_UV - 0.5;
	c *= 1.0 - corners * smoothstep(0.10, 0.52, dot(q, q) * 1.3);
	float raw = dot(c, vec3(0.32, 0.50, 0.30));
	c = mix(vec3(raw), c, colour);
	c = c * gain / (1.0 + c * (gain - 1.0));
	float l = raw * gain / (1.0 + raw * (gain - 1.0));
	vec3 green = vec3(l * l * 0.55, l, l * 0.38 + l * l * 0.2) + vec3(0.0, 0.03, 0.01);
	COLOR = vec4(mix(c, green, night), 1.0);
}
