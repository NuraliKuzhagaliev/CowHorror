shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
// The river flows: two layers of the same water texture slide along the current at different speeds, the surface
// heaves a little and glints come and go (after the map artist's river_water.gdshader). Nearest filtering, as all the
// PS1 surfaces. RiverWater puts it on the water of the maps.

uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap, repeat_enable;
// Where the water goes (world x and z) and how fast (metres a second).
uniform vec2 flow_dir = vec2(1.0, 0.0);
uniform float flow_speed = 0.45;
// Metres one repeat of the texture covers.
uniform float tile = 6.0;
uniform float ripple_height = 0.035;
uniform float ripple_length = 6.0;
uniform float glint = 0.12;
// Texels brighter than this are the light strokes of the texture. Far off they melt into the rest and glint no more.
uniform vec2 stroke = vec2(0.03, 0.07);

varying vec3 world_at;

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += ripple_height * sin(world_at.x / ripple_length * TAU + TIME * 1.3)
		* cos(world_at.z / (ripple_length * 1.4) * TAU - TIME * 0.9);
}

void fragment() {
	vec2 along = normalize(flow_dir);
	vec2 across = vec2(-along.y, along.x);
	vec2 uv = world_at.xz / tile;
	// The texture moves against its own coordinates: minus, so that the picture goes the way the water does.
	vec2 slow = uv * 1.37 + vec2(0.31, 0.17) - along * TIME * flow_speed * 0.6 / tile + across * sin(TIME * 0.21) * 0.04;
	vec2 fast = uv - along * TIME * flow_speed / tile;
	vec3 top = texture(albedo_tex, fast).rgb;
	vec3 colour = mix(top, texture(albedo_tex, slow).rgb, 0.5);
	// Each patch of strokes lights up and goes out in its own time.
	vec2 patch_at = floor(fast * 8.0);
	float turn = fract(sin(dot(patch_at, vec2(12.9898, 78.233))) * 43758.5453) * TAU;
	float spark = smoothstep(stroke.x, stroke.y, dot(top, vec3(0.333))) * max(sin(TIME * 1.1 + turn), 0.0);
	ALBEDO = colour + spark * glint;
	ROUGHNESS = 0.6;
	SPECULAR = 0.15;
}
