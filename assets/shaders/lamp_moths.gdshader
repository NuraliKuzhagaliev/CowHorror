shader_type spatial;
// Moths round a lamp (LampMoths): each speck has its own way round it, a sum of a few circles, and darts off now and then.
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float reach = 0.75;
// 0 none is there, 1 all of them; driven off they fly outwards, coming back they turn up one after another.
uniform float there = 1.0;
uniform bool fleeing = false;
uniform vec4 lit : source_color = vec4(0.93, 0.86, 0.68, 1.0);
uniform vec4 dark : source_color = vec4(0.34, 0.27, 0.18, 1.0);
varying float shade;

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	float t = TIME * mix(1.5, 2.9, own.x) + own.y * 40.0;
	vec3 at = vec3(sin(t) + 0.5 * sin(t * 2.7 + own.z * 6.0), 0.55 * sin(t * 1.37 + own.x * 6.0) + 0.3 * sin(t * 3.9), cos(t * 1.09) + 0.5 * sin(t * 3.1 + own.y * 5.0));
	float dart = pow(max(sin(TIME * 0.7 + own.z * 6.28), 0.0), 10.0);
	at *= reach * mix(0.35, 0.8, own.z) * (1.0 + dart * 1.6);
	float size = 1.0;
	if (fleeing) {
		at += normalize(at + vec3(0.01)) * (1.0 - there) * 5.0;
		size = smoothstep(0.0, 0.35, there);
	} else {
		size = step(own.w, there);
	}
	// The wings beat: the speck is wide and narrow by turns.
	float beat = abs(sin(TIME * mix(28.0, 41.0, own.y) + own.x * 6.0));
	vec2 wing = VERTEX.xy * vec2(mix(0.3, 1.0, beat), mix(1.0, 0.75, beat)) * size;
	float tilt = t * 1.7;
	wing = mat2(vec2(cos(tilt), sin(tilt)), vec2(-sin(tilt), cos(tilt))) * wing;
	vec4 middle = VIEW_MATRIX * MODEL_MATRIX * vec4(at, 1.0);
	middle.xy += wing;
	POSITION = PROJECTION_MATRIX * middle;
	shade = mix(0.35, 1.0, beat) * mix(1.0, 0.45, clamp(length(at) / (reach * 1.6), 0.0, 1.0));
}

void fragment() {
	// A V of two wings, not a square.
	vec2 p = abs(UV - vec2(0.5)) * 2.0;
	if (p.y > 0.35 + p.x * 0.65 || p.x < 0.08 && p.y > 0.5) {
		discard;
	}
	ALBEDO = mix(dark.rgb, lit.rgb, shade);
}
