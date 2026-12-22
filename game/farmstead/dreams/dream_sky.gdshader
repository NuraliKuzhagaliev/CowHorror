// The sky of a dream, on the inner walls of its cube (after the artist's v14 shader). First a REAL night sky (or black
// emptiness under the bridge), so the sleeper does not know they sleep. Then morph 0 -> 1: the stars twitch, the picture
// tears, the sky reddens and white noise under a dark red filter eats it pixel by pixel. Driven by Dream.
//   style     0 emptiness, 1 a clear night (stars, Milky Way, moon), 2 late dusk with clouds
//   morph     0 the real sky, 1 nothing but noise
//   pressure  how hard the sleeper is being woken: faster, redder, torn in strips, flashes
//   flash     noise over everything for a moment
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;

uniform int style = 1;
uniform float morph : hint_range(0.0, 1.0) = 0.0;
uniform float pressure : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec3 moon_dir = vec3(-0.42, 0.52, -0.74);
uniform vec3 tint = vec3(0.55, 0.04, 0.04);
uniform float red_amount : hint_range(0.0, 1.0) = 0.75;
uniform float brightness : hint_range(0.0, 2.0) = 0.32;
uniform float pixel = 5.0;
uniform float fps = 10.0;

varying vec3 local_pos;
varying vec3 local_cam;

float hash(vec2 p) {
	// Without a sine: that one makes stripes of big numbers.
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float hash3(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float vnoise(vec3 x) {
	vec3 i = floor(x), f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) {
	float s = 0.0, a = 0.5;
	for (int i = 0; i < 5; i++) { s += a * vnoise(p); p = p * 2.03 + 7.1; a *= 0.5; }
	return s;
}

vec3 stars(vec3 d, float dens, float keep, float jitter) {
	vec3 p = d * dens;
	vec3 ip = floor(p);
	float h = hash3(ip + 3.7);
	if (h > keep) { return vec3(0.0); }
	vec3 o = vec3(hash3(ip + 11.1), hash3(ip + 23.3), hash3(ip + 41.9)) * 0.4 + 0.3;
	o += (vec3(hash3(ip + floor(TIME * 12.0)), hash3(ip - floor(TIME * 12.0)), h) - 0.5) * jitter;     // the stars twitch
	vec3 c = normalize(ip + o);
	float dist = length(d - c) * dens;
	float mag = pow(hash3(ip + 77.0), 9.0);
	float tw = 0.8 + 0.2 * sin(TIME * (2.0 + 5.0 * h / keep) + h * 900.0);
	float b = smoothstep(0.045 + 0.15 * mag, 0.0, dist) * (0.09 + 0.25 * hash3(ip + 31.0) + 1.8 * mag) * tw;
	float t = hash3(ip + 5.0);
	return b * mix(vec3(1.0, 0.82, 0.62), vec3(0.72, 0.84, 1.0), t);
}

vec3 night(vec3 d, float jit) {
	float up = clamp(d.y, 0.0, 1.0);
	vec3 col = mix(vec3(0.030, 0.040, 0.062), vec3(0.0050, 0.0095, 0.0250), pow(up, 0.42));
	vec3 m = normalize(moon_dir);
	float mc = dot(d, m);
	// the Milky Way
	vec3 axis = normalize(vec3(0.62, 0.30, 0.72));
	float band = exp(-pow(dot(d, axis) * 4.2, 2.0));
	float dust = fbm(d * 5.0 + 3.0);
	float mw = band * smoothstep(0.25, 0.75, fbm(d * 3.2)) ;
	mw *= 1.0 - 0.8 * exp(-pow(dot(d, axis) * 13.0 + (dust - 0.5) * 3.0, 2.0));
	vec3 st = stars(d, 46.0, 0.30, jit) + stars(d, 95.0, 0.22 + 0.4 * band, jit) * 0.55 + stars(d, 170.0, 0.12 + 0.6 * band, jit) * 0.3;
	col += st * smoothstep(-0.02, 0.22, d.y) + mw * vec3(0.085, 0.086, 0.110);
	// the moon with its seas and halo
	float r = acos(clamp(mc, -1.0, 1.0));
	vec3 q = d * 38.0;
	float disc = smoothstep(0.0385, 0.0370, r);
	float maria = smoothstep(0.42, 0.62, fbm(q * 1.4)) * 0.5 + 0.12 * vnoise(q * 9.0);
	vec3 mcol = vec3(0.92, 0.89, 0.80) * (1.0 - 0.62 * maria) * (1.0 - 0.35 * pow(r / 0.0385, 4.0));
	col = mix(col, mcol, disc);
	col += vec3(0.55, 0.62, 0.78) * (0.10 * exp(-r * 26.0) + 0.030 * exp(-r * 6.0)) * (1.0 - disc);
	// thin high clouds lit by the moon
	vec2 cp = d.xz / (max(d.y, 0.0) + 0.16);
	float cl = fbm(vec3(cp * vec2(0.9, 1.7), TIME * 0.012) + vec3(TIME * 0.02, 0.0, 0.0));
	float cov = smoothstep(0.50, 0.74, cl) * smoothstep(0.02, 0.25, d.y);
	float lit = 0.35 + 1.6 * exp(-r * 3.0);
	col = mix(col, vec3(0.040, 0.047, 0.064) * lit + vec3(0.30, 0.30, 0.31) * exp(-r * 11.0) * 0.6, cov * 0.8);
	return col;
}

vec3 dusk(vec3 d, float jit) {
	float up = clamp(d.y, 0.0, 1.0);
	vec3 col = mix(vec3(0.026, 0.038, 0.062), vec3(0.0055, 0.0105, 0.029), pow(up, 0.55));
	float west = pow(clamp(dot(normalize(d.xz + 1e-4), normalize(vec2(0.25, -1.0))) * 0.5 + 0.5, 0.0, 1.0), 3.0);
	col += west * (vec3(0.42, 0.125, 0.035) * exp(-up * 15.0) + vec3(0.12, 0.060, 0.050) * exp(-up * 6.0) + vec3(0.010, 0.026, 0.036) * exp(-up * 2.2));
	col += stars(d, 46.0, 0.30, jit) * smoothstep(0.15, 0.55, d.y) + stars(d, 95.0, 0.15, jit) * 0.4 * smoothstep(0.3, 0.7, d.y);
	vec2 cp = d.xz / (max(d.y, 0.0) + 0.12);
	float cl = fbm(vec3(cp * vec2(0.45, 1.5), 2.0 + TIME * 0.008) + vec3(TIME * 0.015, 0.0, 0.0));
	float cov = smoothstep(0.44, 0.70, cl) * smoothstep(0.0, 0.10, d.y);
	float under = smoothstep(0.75, 0.45, cl);                                       // thin edges glow from below
	vec3 cc = vec3(0.011, 0.013, 0.021) + west * under * vec3(0.30, 0.085, 0.040) * exp(-up * 4.5);
	return mix(col, cc, cov * 0.88);
}

void vertex() {
	local_pos = VERTEX;
	local_cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	float rate = fps + pressure * 36.0;
	float t = mod(floor(TIME * rate), 997.0);
	vec2 p = floor(FRAGCOORD.xy / pixel);
	// the real sky; while it breaks, rows of the picture are torn sideways
	vec3 d = normalize(local_pos - local_cam);
	float row = floor(FRAGCOORD.y / (pixel * 5.0));
	float g = smoothstep(0.02, 0.5, morph);
	float rip = step(1.0 - 0.22 * g, hash(vec2(row, t * 0.37))) * (hash(vec2(t, row)) - 0.5) * 0.35 * g;
	float ca = cos(rip), sa = sin(rip);
	d.xz = mat2(vec2(ca, sa), vec2(-sa, ca)) * d.xz;
	vec3 real = vec3(0.0);
	if (morph < 0.999 && style == 1) { real = night(d, g * 0.6); }
	if (morph < 0.999 && style == 2) { real = dusk(d, g * 0.6); }
	float lum = dot(real, vec3(0.3, 0.6, 0.1));
	real = mix(real, vec3(lum * 2.2 + 0.006, lum * 0.18, lum * 0.14), smoothstep(0.08, 0.6, morph));      // it reddens
	// the noise
	float n = hash(p + vec2(t * 17.13, t * 31.71));
	float tear = step(0.985 - pressure * 0.25, hash(vec2(row, t)));
	n = mix(n, hash(vec2(p.x + t * 91.0, row)), tear);
	float fl = step(0.996 - pressure * 0.04, hash(vec2(t, 7.0))) * pressure;
	n = n * n;
	vec3 c = vec3(n) * (brightness + pressure * 0.35);
	c = mix(c, c * tint * 3.0, clamp(red_amount + pressure * 0.5, 0.0, 1.0));
	c += vec3(fl);
	// the noise comes through in patches, pixel by pixel
	float seep = fbm(d * 2.6 + vec3(0.0, TIME * 0.03, 0.0));
	float w = morph >= 0.999 ? 1.0 : smoothstep(0.0, 0.55, morph * 1.45 - seep) * step(0.001, morph);
	w = max(w, flash);
	float mask = w > 0.002 ? step(hash(p * 1.7 + vec2(t * 3.1, 9.0)) + 0.004, w) : 0.0;
	real += (hash(FRAGCOORD.xy + fract(TIME)) - 0.5) * 0.0016;                         // no bands on the gradient
	ALBEDO = mix(real, c * mix(0.35, 1.0, w), mask);
}
