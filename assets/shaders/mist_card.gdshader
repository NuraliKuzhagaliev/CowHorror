shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// One card of a bank of mist (game/rendering/mist_bank.gd): a soft, torn puff that always faces the eye, rolls slowly
// and fades where it meets the ground and right in front of the eyes, so no card is ever seen as a card.

uniform vec3 mist_color : source_color = vec3(0.16, 0.2, 0.27);
uniform float density : hint_range(0.0, 1.0) = 0.5;
// How much the mist is disturbed (something moves in it): 0 rolls slowly, 1 boils.
uniform float stir : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;

varying flat float seed;

float hash12(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x),
		mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x),
		f.y);
}

void vertex() {
	seed = INSTANCE_CUSTOM.x;
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 centre = MODEL_MATRIX[3].xyz;
	float roll = TIME * 0.12 + seed * 40.0;
	centre += vec3(sin(roll), 0.25 * sin(roll * 1.7), cos(roll * 0.8)) * 0.7;
	vec3 view_centre = (VIEW_MATRIX * vec4(centre, 1.0)).xyz;
	view_centre.xy += VERTEX.xy * size * vec2(1.0, 0.6) * (1.0 + stir * 0.25 * sin(TIME * 3.0 + seed * 20.0));
	VERTEX = view_centre;
	MODELVIEW_MATRIX = mat4(1.0);
}

void fragment() {
	vec2 from_middle = UV * 2.0 - 1.0;
	// A fixed speed: TIME times something that changes would make the mist jump. Being stirred only tears it more.
	vec2 flow = vec2(TIME * 0.05, -TIME * 0.02) + seed * 17.0;
	float torn = value_noise(UV * 3.0 + flow) * 0.65 + value_noise(UV * 8.0 - flow * 1.6) * 0.35;
	float puff = smoothstep(1.0, 0.15, length(from_middle)) * smoothstep(0.25 + 0.1 * stir, 0.75, torn);
	float depth = texture(depth_tex, SCREEN_UV).x;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float soft = clamp((VERTEX.z - behind.z / behind.w) / 1.2, 0.0, 1.0);
	float near_eye = smoothstep(0.8, 4.5, -VERTEX.z);
	ALBEDO = mist_color;
	ALPHA = clamp(puff * density * soft * near_eye, 0.0, 1.0);
}
