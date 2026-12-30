// The way of one insect of the swarm (LocustSwarm): out of the field, over the road, down to the river. Everything is
// reckoned from the clock and the four numbers of the instance: nothing is sent, nothing is moved by the processor, and
// every player sees the same swarm. Space of the node: -Z is the way of the swarm, X runs along the road, y 0 is the road.

uniform float clock = -100.0;       // seconds since the fence gave way
uniform float told_at = -1.0;       // TIME of the picture that clock was meant for (ShaderClock), below 0: not told
uniform float lasts = 8.0;          // so long new ones keep coming
uniform float speed = 17.0;         // metres a second
uniform vec2 from_to = vec2(26.0, -34.0); // z where they rise and where they are gone
uniform float wide = 7.0;           // half the width of the stream along the road
uniform float aside = 0.0;           // the middle of the stream, along the road
uniform float high = 5.0;
uniform float hops = 0.0;           // above 0: it does not fly, it jumps this often on its way
uniform float ground[9];            // the ground under the stream, from from_to.x to from_to.y

float swarm_hash(float n) {
	return fract(sin(n * 91.345 + 7.13) * 47453.5453);
}

float ground_under(float share) {
	float at = clamp(share, 0.0, 1.0) * 8.0;
	int low = int(min(floor(at), 7.0));
	return mix(ground[low], ground[low + 1], at - float(low));
}

// Where it is (xyz) and whether it is there at all (w).
vec4 swarm_place(vec4 seed) {
	// The engine also asks where it was a picture ago, with the TIME of then: that is how it knows the way it flies.
	float moment = clock + (told_at < 0.0 ? 0.0 : clamp(TIME - told_at, -0.1, 0.1));
	float way = from_to.x - from_to.y;
	float flight = way / (speed * mix(0.72, 1.28, seed.w));
	// The front of the swarm reaches the fence at clock 0: the first set out earlier.
	float lead = (from_to.x - 6.0) / speed;
	float t = moment + lead - seed.x * flight;
	float turn = floor(t / flight);
	float share = fract(t / flight);
	float set_out = seed.x * flight + turn * flight - lead;
	float thick = smoothstep(-lead, 0.6 - lead, set_out) * (1.0 - smoothstep(lasts - lead - 3.0, lasts - lead, set_out));
	float there = step(0.0, t) * step(swarm_hash(turn + seed.w * 53.0 + seed.y * 17.0), thick);
	float z = mix(from_to.x, from_to.y, share);
	float side = aside + (seed.y * 2.0 - 1.0) * wide * (1.0 + 0.35 * share);
	side += sin(share * 9.0 + seed.w * 40.0) * 0.7 + sin(moment * 2.6 + seed.z * 30.0) * 0.3;
	float rise = smoothstep(0.0, 0.32, share) * (1.0 - 0.45 * smoothstep(0.6, 1.0, share));
	float up = 0.12 + pow(seed.z, 1.7) * high * mix(0.35, 1.0, rise);
	up += sin(z * 0.38 + moment * 5.0 + seed.y * 5.0) * 0.45 * rise * seed.z;
	if (hops > 0.0) {
		up = 0.02 + abs(sin((share + seed.w) * hops * PI)) * (0.12 + 0.35 * seed.z);
	}
	return vec4(side, ground_under(share) + up, z, there);
}
