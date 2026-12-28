// Walls stop light (RoomLight): a room is a box in the world with its own share of the light of the open air. The table is
// one small texture, a row a room: (middle x, middle z, half x, half z), (cos, sin, floor, ceiling), (share, number).

global uniform sampler2D room_table : filter_nearest, repeat_disable;
global uniform float room_count;
// How far the eyes have got used to the dark (0..1), and how far they need no light at all (the camcorder's NightShot).
global uniform float room_eyes;
global uniform float room_off;

// How deep inside the box of a room its own light is reached (metres): in a doorway the dark begins at once, not in a line.
const float ROOM_EDGE = 0.22;
const float ROOM_EYES_GAIN = 2.6;

// The share of the outdoor light at this point of the world (x), and the number of its room, 0 in the open (y).
vec2 room_of(vec3 at) {
	int count = int(room_count + 0.5);
	for (int i = 0; i < count; i++) {
		vec4 place = texelFetch(room_table, ivec2(0, i), 0);
		vec4 turn = texelFetch(room_table, ivec2(1, i), 0);
		vec2 away = at.xz - place.xy;
		away = abs(vec2(turn.x * away.x + turn.y * away.y, turn.x * away.y - turn.y * away.x));
		vec2 inside = place.zw - away;
		if (inside.x > 0.0 && inside.y > 0.0 && at.y > turn.z && at.y < turn.w) {
			vec2 more = texelFetch(room_table, ivec2(2, i), 0).xy;
			float share = min(mix(more.x, more.x * ROOM_EYES_GAIN, room_eyes), max(more.x, 1.0));
			share = mix(1.0, share, clamp(min(inside.x, inside.y) / ROOM_EDGE, 0.0, 1.0));
			return vec2(mix(share, 1.0, room_off), more.y);
		}
	}
	return vec2(1.0, 0.0);
}

// The same for a face at a point seen from the eye: a hand's breadth before it, so the inner face of a wall is in the room
// and the outer face is not.
vec2 room_before(vec3 vertex, vec3 normal, mat4 from_view) {
	return room_of((from_view * vec4(vertex, 1.0)).xyz + (from_view * vec4(normal, 0.0)).xyz * 0.25);
}
