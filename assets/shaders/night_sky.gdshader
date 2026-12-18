shader_type sky;
// The night sky of the open-air chapters: a dark gradient, a field of small twinkling stars, a few small
// clouds drifting with the wind, and the moon where the level's directional light stands. Dusk uses the
// same shader with the stars off. Everything is cheap on purpose (a handful of hashes per pixel).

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
// How fast the clouds drift (sky units a second) before the wind adds to it.
uniform vec2 cloud_drift = vec2(0.010, 0.004);
// The moon (the directional light of the sky), its size in radians and its colour. 0 hides it.
uniform float moon_amount : hint_range(0.0, 1.0) = 1.0;
uniform float moon_size = 0.028;
uniform vec3 moon_color : source_color = vec3(0.75, 0.82, 1.0);

global uniform float wind_strength;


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

void sky() {
	vec3 dir = EYEDIR;
	float up = dir.y;
	vec3 colour;
	if (up >= 0.0) {
		colour = mix(horizon_color, top_color, smoothstep(0.0, 0.55, up));
	} else {
		colour = mix(horizon_color, ground_color, smoothstep(0.0, -0.25, up));
	}

	// Small clouds: a flat layer seen in perspective, drifting downwind. cover is 0 outside a cloud.
	float cover = 0.0;
	if (up > 0.02 && cloud_amount > 0.0) {
		vec2 plane = dir.xz / (up + 0.2);
		plane = plane * 1.15 + cloud_drift * TIME * (0.7 + 2.0 * wind_strength);
		float n = fbm(plane);
		float edge = mix(0.78, 0.52, cloud_amount);
		cover = smoothstep(edge, edge + 0.1, n) * smoothstep(0.02, 0.22, up);
		// A paler edge where the cloud is thin, so the moonlight seems to reach through.
		float thin = 1.0 - smoothstep(edge, edge + 0.22, n);
		vec3 lit = cloud_color * (0.8 + 0.9 * thin);
		if (LIGHT0_ENABLED && moon_amount > 0.0) {
			// Clouds near the moon are lit from behind: a pale rim.
			lit += moon_color * 0.22 * moon_amount * pow(max(dot(dir, LIGHT0_DIRECTION), 0.0), 5.0) * (0.4 + thin);
		}
		colour = mix(colour, lit, cover * 0.9);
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
			float bright = 0.55 + 0.9 * rank;
			float twinkle = 0.72 + 0.28 * sin(TIME * (1.5 + 3.0 * rank) + h * 600.0);
			float low = smoothstep(0.015, 0.22, up);
			colour += vec3(0.85, 0.92, 1.0) * shape * 1.4 * bright * twinkle * low * star_amount * (1.0 - cover);
		}
	}

	// The moon: a pale disc with a soft halo, dimmed by cloud.
	if (moon_amount > 0.0 && LIGHT0_ENABLED) {
		float along = dot(dir, LIGHT0_DIRECTION);
		float angle = acos(clamp(along, -1.0, 1.0));
		float disc = smoothstep(moon_size, moon_size * 0.85, angle);
		float halo = exp(-angle * 7.0) * 0.28;
		colour += moon_color * (disc * 3.4 + halo) * moon_amount * (1.0 - cover * 0.8) * step(0.0, up + 0.1);
	}
	COLOR = colour;
}
