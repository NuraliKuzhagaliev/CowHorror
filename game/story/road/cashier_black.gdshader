shader_type spatial;
// The cashier runs out black as a clot of the dark; his real look comes through in blotches (after the artist's
// cashier_black.gdshader of map set v15). reveal 0: black, its edge crawling; 1: the model as it is.
render_mode cull_disabled, specular_disabled;

uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float reveal : hint_range(0.0, 1.0) = 0.0;
varying vec3 at;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1.0, 0.0, 0.0)), f.x), mix(hash(i + vec3(0.0, 1.0, 0.0)), hash(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(hash(i + vec3(0.0, 0.0, 1.0)), hash(i + vec3(1.0, 0.0, 1.0)), f.x), mix(hash(i + vec3(0.0, 1.0, 1.0)), hash(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}

void vertex() {
	at = VERTEX;
	float crawl = noise(VERTEX * 6.0 + vec3(0.0, -TIME * 5.0, TIME * 2.0)) - 0.35;
	VERTEX += NORMAL * max(crawl, 0.0) * 0.14 * (1.0 - reveal);
}

void fragment() {
	vec4 skin = texture(albedo_tex, UV) * tint;
	vec3 blocks = floor(at * 26.0) / 26.0;
	float blot = noise(blocks * 5.0) * 0.65 + noise(blocks * 13.0 + 7.0) * 0.35;
	float shown = smoothstep(blot - 0.08, blot + 0.10, reveal * 1.25 - 0.12);
	shown = floor(shown * 5.0 + 0.5) / 5.0;
	ALBEDO = skin.rgb * shown;
	ROUGHNESS = 1.0;
	// While he is black no lamp takes hold of him.
	AO = shown;
	AO_LIGHT_AFFECT = 1.0;
}
