// Locusts on a pane of glass (WindowLocusts): each comes flying in when its turn has come, sits, walks a hand's breadth now
// and then, turns, and tries its wings. UV2.x: 0 body, 1 wing; UV2.y: metres from the hinge. INSTANCE_CUSTOM.w: its number.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled, shadows_disabled;

uniform float sitting = 0.0;
varying vec3 paint;

float walk(float t, float seed) {
	// Stands for most of the time, then a few quick steps.
	float turn = floor(t);
	float from = fract(sin(turn * 12.9898 + seed * 78.233) * 43758.5453);
	float to = fract(sin((turn + 1.0) * 12.9898 + seed * 78.233) * 43758.5453);
	return mix(from, to, smoothstep(0.86, 1.0, fract(t))) - 0.5;
}

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	float come = clamp((sitting - own.w) * 0.8, 0.0, 1.0);
	float away = pow(1.0 - come, 1.6);
	float t = TIME * mix(0.09, 0.2, own.x) + own.y * 50.0;
	// In the air or trying its wings.
	float tries = step(0.93, fract(TIME * 0.11 * mix(0.7, 1.4, own.z) + own.x * 9.0));
	float flies = max(step(0.001, away), tries * 0.75);
	float beat = sin(TIME * 52.0 + own.y * 300.0) * flies;
	vec3 at = VERTEX;
	// At rest the wings lie along the back.
	at.x -= UV2.x * sign(at.x) * UV2.y * 0.72 * (1.0 - flies);
	at.y += UV2.x * (UV2.y * beat * 1.2 + 0.0025);
	float turned = walk(t * 0.7, own.z) * 1.6 + sin(TIME * 9.0 + own.y * 60.0) * 0.5 * step(0.001, away);
	float c = cos(turned);
	float s = sin(turned);
	at.xz = mat2(vec2(c, s), vec2(-s, c)) * at.xz;
	NORMAL.xz = mat2(vec2(c, s), vec2(-s, c)) * NORMAL.xz;
	at.x += walk(t, own.x) * 0.13;
	at.z += walk(t + 7.3, own.y) * 0.1;
	// Straight off the glass, in a crooked line.
	at.y += away * 1.5;
	at.x += away * sin(away * 9.0 + own.x * 6.3) * 0.5;
	at.z += away * cos(away * 7.0 + own.y * 6.3) * 0.4;
	VERTEX = at * step(0.0001, come);
	paint = COLOR.rgb * mix(0.65, 1.1, own.y);
}

void fragment() {
	ALBEDO = paint;
	BACKLIGHT = paint * 0.75;
	// The shop behind the glass shines through the wings.
	EMISSION = paint * 0.16;
	ROUGHNESS = 1.0;
}
