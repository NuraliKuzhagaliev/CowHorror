shader_type canvas_item;
// The farmer screams in somebody's face (FaceScream): the picture is torn into strips, colours come apart, noise eats it.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float power : hint_range(0.0, 1.0) = 0.0;
uniform float strips = 26.0;
// The grain of the noise in pixels of the picture it is laid over.
uniform float pixel = 3.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	float t = floor(TIME * 18.0);
	float strip = floor(SCREEN_UV.y * strips + hash(vec2(t, 3.0)) * 4.0);
	float torn = step(1.0 - 0.5 * power, hash(vec2(strip, t)));
	vec2 uv = SCREEN_UV;
	uv.x = fract(uv.x + (hash(vec2(strip, t + 7.0)) - 0.5) * 0.35 * power * torn);
	float apart = 0.02 * power * (0.4 + torn);
	vec3 c = vec3(texture(screen_tex, uv + vec2(apart, 0.0)).r, texture(screen_tex, uv).g, texture(screen_tex, uv - vec2(apart, 0.0)).b);
	vec2 cell = floor(SCREEN_UV / SCREEN_PIXEL_SIZE / pixel);
	float noise = hash(cell + vec2(t * 17.1, t * 31.7));
	c = mix(c, vec3(noise * 0.8), step(1.0 - 0.2 * power * torn - 0.02 * power, hash(cell * 1.7 + t)));
	COLOR = vec4(c, 1.0);
}
