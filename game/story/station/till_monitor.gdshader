shader_type spatial;
render_mode unshaded, shadows_disabled;
// A worn black and white tube, soft and calm: the goods on the shelves melt into grey, the floor is pale, whoever stands on it is
// dark. One slow bar goes over it, nothing in it is as small as its own pixels.

uniform sampler2D view : source_color, filter_linear, repeat_disable;
uniform float power = 1.0;
uniform float white = 0.3;
const vec2 STEP = vec2(2.2) / vec2(192.0, 144.0);

float grey_at(vec2 at) {
	return dot(texture(view, at).rgb, vec3(0.35, 0.5, 0.15));
}

void fragment() {
	vec2 at = UV - 0.5;
	at *= 1.0 + dot(at, at) * 0.12;
	at += 0.5;
	float grey = grey_at(at) * 2.0;
	grey += grey_at(at + vec2(STEP.x, 0.0)) + grey_at(at - vec2(STEP.x, 0.0));
	grey += grey_at(at + vec2(0.0, STEP.y)) + grey_at(at - vec2(0.0, STEP.y));
	grey = smoothstep(0.02, white, grey / 6.0);
	float bar = smoothstep(0.12, 0.0, abs(fract(at.y - TIME * 0.09) - 0.5));
	grey = grey * 0.92 + bar * 0.05;
	vec2 rim = smoothstep(vec2(0.0), vec2(0.04), at) * smoothstep(vec2(0.0), vec2(0.04), 1.0 - at);
	ALBEDO = mix(vec3(0.012), vec3(0.78, 0.86, 0.88) * grey * rim.x * rim.y + vec3(0.012), power);
}
