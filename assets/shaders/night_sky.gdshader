shader_type sky;
// The night sky of the open-air chapters: a dark gradient, a field of small twinkling stars, broken clouds that
// creep across it, and the moon where the level's directional light stands. Dusk uses the same shader with the
// stars off and `dusk_amount` up. Everything is cheap on purpose (a handful of hashes per pixel).
//
// The clouds move at one constant, barely visible speed. Never multiply TIME by something that changes (the wind did
// that here): the product jumps by "seconds played" times the change, and the whole sky slides with every gust.

uniform vec3 top_color : source_color = vec3(0.008, 0.011, 0.03);
uniform vec3 horizon_color : source_color = vec3(0.045, 0.055, 0.1);
uniform vec3 ground_color : source_color = vec3(0.02, 0.02, 0.03);
// 0 = no stars (dusk), 1 = the full night.
uniform float star_amount : hint_range(0.0, 1.0) = 1.0;
// Share of the star cells that hold a star.
uniform float star_density = 0.018;
// Share of the sky the small clouds cover, and their colour.
uniform float cloud_amount : hint_range(0.0, 1.0) = 0.5;
uniform vec3 cloud_color : source_color = vec3(0.05, 0.06, 0.1);
// How fast the clouds creep (sky units a second): one cloud's width in about five minutes.
uniform vec2 cloud_drift = vec2(0.0016, 0.0006);
// The steps of the cloud's shading: few and dithered, the way a PS1 sky is painted.
uniform float cloud_steps = 5.0;
// The moon (the directional light of the sky), its size in radians and its colour. 0 hides it.
uniform float moon_amount : hint_range(0.0, 1.0) = 1.0;
uniform float moon_size = 0.028;
uniform vec3 moon_color : source_color = vec3(0.75, 0.82, 1.0);
// How bright the disc is and how much it lights the sky and the clouds round it.
uniform float moon_disc = 1.3;
uniform float moon_glow = 0.35;

// After sunset (all off at night): a third colour between the horizon and the top, a cooler side of the sky, and long
// thin veils of cloud lit from below.
uniform float dusk_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec3 mid_color : source_color = vec3(0.88, 0.69, 0.69);
uniform vec3 cool_color : source_color = vec3(0.6, 0.55, 0.69);
uniform vec2 cool_side = vec2(1.0, 0.0);
uniform vec3 veil_color : source_color = vec3(0.95, 0.67, 0.6);
uniform vec3 veil_shade : source_color = vec3(0.68, 0.55, 0.62);


float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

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

float fbm(vec2 p) {
	float sum = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		sum += amp * value_noise(p);
		p *= 2.03;
		amp *= 0.5;
	}
	return sum;
}

// The sky after sunset. The veils lie in long flat bands, as high thin cloud does near the horizon.
vec3 dusk(vec3 dir, vec3 colour) {
	float up = max(dir.y, 0.0);
	vec3 sky = mix(horizon_color, mid_color, smoothstep(0.0, 0.3, up));
	sky = mix(sky, top_color, smoothstep(0.35, 0.95, up));
	vec2 flat_dir = normalize(dir.xz + vec2(0.0001));
	float side = dot(flat_dir, cool_side);
	float across = dot(flat_dir, cool_side.yx * vec2(-1.0, 1.0));
	sky = mix(sky, cool_color, 0.8 * smoothstep(-0.4, 1.0, side) * smoothstep(0.1, 0.6, up));
	// Long and flat: the noise runs slowly round the horizon and fast upwards, and is bent a little.
	vec2 band = vec2(side * 1.5 + across * 0.6, up * 9.0 + across * 0.5 - side * 0.3) + cloud_drift * TIME * 2.0;
	band.y += (value_noise(band * vec2(1.7, 0.6) + 5.3) - 0.5) * 1.1;
	float n = fbm(band + 11.0);
	float seen = smoothstep(0.02, 0.14, up) * (1.0 - smoothstep(0.5, 0.9, up) * 0.75);
	sky = mix(sky, veil_color, smoothstep(0.47, 0.66, n) * 0.78 * seen);
	sky = mix(sky, veil_shade, smoothstep(0.45, 0.27, n) * 0.75 * seen);
	return mix(colour, sky, dusk_amount);
}

void sky() {
	vec3 dir = EYEDIR;
	float up = dir.y;
	vec3 colour;
	if (up >= 0.0) {
		colour = mix(horizon_color, top_color, smoothstep(0.0, 0.55, up));
	} else {
		colour = mix(horizon_color, ground_color, smoothstep(0.0, -0.25, up));
	}
	if (dusk_amount > 0.0 && up >= 0.0) {
		colour = dusk(dir, colour);
	}

	// Clouds: a flat layer seen in perspective. cover is 0 outside a cloud. The layer is stretched along the drift, its
	// outline is torn by a finer noise, and it thins out towards the horizon, where the haze takes over.
	float cover = 0.0;
	if (up > 0.02 && cloud_amount > 0.0) {
		vec2 plane = dir.xz / (up + 0.2) * vec2(0.95, 1.5) + cloud_drift * TIME;
		float n = fbm(plane) + (value_noise(plane * 9.0 + 31.7) - 0.5) * 0.09;
		float edge = mix(0.78, 0.5, cloud_amount);
		cover = smoothstep(edge, edge + 0.16, n) * smoothstep(0.03, 0.3, up);
		// Thick in the middle, paler where it is thin, so the moonlight seems to reach through.
		float thin = 1.0 - smoothstep(edge, edge + 0.26, n);
		vec3 lit = cloud_color * (0.42 + 0.75 * thin);
		if (LIGHT0_ENABLED && moon_amount > 0.0) {
			// Clouds near the moon are lit from behind: a pale rim.
			lit += moon_color * 0.3 * moon_glow * moon_amount * pow(max(dot(dir, LIGHT0_DIRECTION), 0.0), 9.0) * (0.25 + thin);
		}
		// Hard steps, broken up by a dither that is fixed to the sky, not to the screen: it does not crawl when you turn.
		float grain = hash12(floor(plane * 150.0)) - 0.5;
		cover = clamp(floor(cover * cloud_steps + 0.5 + grain * 0.8) / cloud_steps, 0.0, 1.0);
		colour = mix(colour, lit, cover * 0.85);
	}

	// Stars: one hashed point inside each cell of a grid laid over the directions.
	if (star_amount > 0.0 && up > 0.015) {
		vec3 grid = dir * 120.0;
		vec3 cell = floor(grid);
		float h = hash13(cell);
		float threshold = 1.0 - star_density;
		if (h > threshold) {
			vec3 jitter = vec3(hash13(cell + 7.1), hash13(cell + 13.7), hash13(cell + 3.3)) - 0.5;
			float dist = length(fract(grid) - 0.5 - jitter * 0.6);
			float shape = smoothstep(0.4, 0.12, dist);
			float rank = (h - threshold) / star_density;
			// Most stars are faint and a few are bright: an even field of equal dots looks like snow.
			float bright = 0.12 + 1.25 * pow(rank, 3.0);
			float twinkle = 0.72 + 0.28 * sin(TIME * (1.5 + 3.0 * rank) + h * 600.0);
			float low = smoothstep(0.015, 0.22, up);
			colour += vec3(0.85, 0.92, 1.0) * shape * 1.4 * bright * twinkle * low * star_amount * (1.0 - smoothstep(0.0, 0.45, cover));
		}
	}

	// The moon: a pale disc with a soft halo, dimmed by cloud.
	if (moon_amount > 0.0 && LIGHT0_ENABLED) {
		float angle = acos(clamp(dot(dir, LIGHT0_DIRECTION), -1.0, 1.0));
		float disc = (1.0 - smoothstep(moon_size * 0.85, moon_size, angle));
		float halo = exp(-angle * 7.0) * 0.28 * moon_glow;
		colour += moon_color * (disc * moon_disc + halo) * moon_amount * (1.0 - cover * 0.8) * step(0.0, up + 0.1);
	}
	COLOR = colour;
}
