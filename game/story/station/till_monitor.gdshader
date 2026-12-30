shader_type spatial;
render_mode unshaded, shadows_disabled;
// A worn black and white tube: grey, lines, a little snow that changes with the picture and not faster, a dark rim.

uniform sampler2D view : source_color, filter_nearest, repeat_disable;
uniform float power = 1.0;

float hash(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 at = UV - 0.5;
	at *= 1.0 + dot(at, at) * 0.18;
	at += 0.5;
	vec3 seen = texture(view, at).rgb;
	float grey = pow(clamp(dot(seen, vec3(0.35, 0.5, 0.15)) * 1.5, 0.0, 1.0), 1.15);
	float snow = hash(floor(at * vec2(192.0, 144.0)) + floor(TIME * 4.0));
	grey = mix(grey, snow, 0.07);
	grey *= 0.82 + 0.18 * step(0.5, fract(at.y * 72.0));
	vec2 rim = smoothstep(vec2(0.0), vec2(0.05), at) * smoothstep(vec2(0.0), vec2(0.05), 1.0 - at);
	ALBEDO = mix(vec3(0.012), vec3(0.72, 0.8, 0.82) * grey * rim.x * rim.y + vec3(0.015), power);
}
