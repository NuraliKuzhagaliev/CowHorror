class_name RiversideStory
extends Node
## Chapter 1 on the new riverside maps, the host's side (docs/story/SCRIPT_2026-12-16.md), as far as it is built:
## the ride with the friend, the petrol station, and the scare in the toilet that only he sees.

enum Phase { RIDE, FAR_RIDE, SHOPPING, GOING_IN, INSIDE, COMING_OUT, CHECK, LEAVE }

const SPEAKER: String = "N1_SPK_ARMAN"
## His bike speed, and the slowest he waits at; he slows when the last player falls behind.
const RIDE_SPEED: float = 6.0
const WAIT_SPEED: float = 1.5
const LAG_FROM: float = 8.0
const LAG_SPAN: float = 20.0
const WALK_SPEED: float = 1.5
const FLEE_SPEED: float = 4.8
## How long he is in the toilet before he runs out (the script: 20 to 30 seconds).
const INSIDE_SECONDS: float = 25.0
## He goes in once somebody is at the counter, or after this long with the team at the station.
const SHOP_SECONDS: float = 40.0
const CHECK_TIMEOUT: float = 40.0
## Lines of the first ride: metres of his route, and the key.
const RIDE_LINES: Array = [[12.0, "FR_RIDE_1"], [90.0, "FR_RIDE_2"], [220.0, "FR_RIDE_3"]]
## His way in the model's own coordinates (both locations share one frame).
const ROUTE_FAR: PackedVector3Array = [
	Vector3(1376.0, 9.6, -78.6), Vector3(1434.7, 9.6, -70.6), Vector3(1480.0, 9.6, -66.0), Vector3(1520.0, 9.6, -60.0),
	Vector3(1553.2, 9.6, -58.2), Vector3(1560.0, 9.4, -80.0), Vector3(1565.5, 9.2, -96.0),
]
const PARKING: Vector3 = Vector3(1565.5, 9.2, -97.3)
const WAY_IN: PackedVector3Array = [
	Vector3(1565.5, 9.2, -96.0), Vector3(1576.5, 9.2, -96.7), Vector3(1578.6, 9.2, -100.4),
	Vector3(1579.6, 9.2, -102.8), Vector3(1582.4, 9.2, -102.9),
]
const COUNTER: Vector3 = Vector3(1579.8, 9.2, -100.2)
## The toilet room in model coordinates (x and z).
const TOILET: Rect2 = Rect2(1580.7, -106.6, 5.6, 5.3)
const DOOR_PATH: NodePath = ^"RiversideFar/DoorWc"

var phase: Phase = Phase.RIDE
var phase_time: float = 0.0
## Seconds he stays inside; tests shorten it.
var inside_seconds: float = INSIDE_SECONDS

var friend: RoadFriend
var narrator: StoryNarrator

var _level: Node3D
var _line: int = 0
var _route: PackedVector3Array
var _busy_clock: float = -100.0


static func create(level: Node3D) -> RiversideStory:
	var story: RiversideStory = RiversideStory.new()
	story.name = "Story"
	story._level = level
	story.narrator = StoryNarrator.new()
	story.narrator.name = "Narrator"
	level.add_child(story.narrator)
	story.friend = RoadFriend.new()
	story.friend.name = "Friend"
	story.friend.position = RiversideKit.ROUTE[1]
	level.add_child(story.friend)
	level.add_child(story)
	# A weak lamp over the bike rack: without it the station's yard is black and the bikes cannot be found.
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.name = "ParkingLamp"
	lamp.omni_range = 9.0
	lamp.light_color = Color(1.0, 0.72, 0.42)
	lamp.light_energy = 1.8
	lamp.position = RiversideKit.to_world(PARKING) + Vector3.UP * 3.2
	level.add_child(lamp)
	return story


func _ready() -> void:
	set_physics_process(multiplayer.is_server())
	multiplayer.peer_connected.connect(_on_peer)


func _on_peer(peer_id: int) -> void:
	if multiplayer.is_server():
		friend.send_state(peer_id)


func _physics_process(delta: float) -> void:
	tick(delta)


## Host: one step of the story. With nobody in the world nothing moves.
func tick(delta: float) -> void:
	var team: Array[Player] = Graybox.players(get_tree())
	if not multiplayer.is_server() or team.is_empty():
		return
	phase_time += delta
	match phase:
		Phase.RIDE:
			_ride(team, true)
		Phase.FAR_RIDE:
			_ride(team, false)
		Phase.SHOPPING:
			_shopping(team)
		Phase.GOING_IN:
			_going_in()
		Phase.INSIDE:
			if phase_time >= inside_seconds:
				_scare()
		Phase.COMING_OUT:
			if not friend.is_moving:
				narrator.say(SPEAKER, "FR_OUT_2")
				_enter(Phase.CHECK)
		Phase.CHECK:
			if team.any(func(player: Player) -> bool: return is_in_toilet(player.global_position)) and phase_time > 2.0:
				narrator.player_line("FR_NOTHING", friend.global_position)
				_leave()
			elif phase_time > CHECK_TIMEOUT:
				_leave()


## The level moved everyone to the second location.
func on_time_skip() -> void:
	if not multiplayer.is_server():
		return
	_route = on_ground(ROUTE_FAR)
	friend.start(_route, RIDE_SPEED)
	_enter(Phase.FAR_RIDE)
	narrator.say(SPEAKER, "FR_FAR_1")


func _enter(next: Phase) -> void:
	phase = next
	phase_time = 0.0


## He rides his route and slows for whoever is furthest behind.
func _ride(team: Array[Player], first: bool) -> void:
	if _route.is_empty():
		_route = on_ground(RiversideKit.ROUTE.slice(1), false)
		friend.start(_route, RIDE_SPEED)
	var lag: float = -INF
	for player: Player in team:
		lag = maxf(lag, friend.distance - PathWalker.project(_route, player.global_position))
	friend.speed = PathWalker.follow_speed(lag, RIDE_SPEED, WAIT_SPEED, LAG_FROM, LAG_SPAN)
	if first:
		while _line < RIDE_LINES.size() and friend.distance >= float(RIDE_LINES[_line][0]):
			narrator.say(SPEAKER, str(RIDE_LINES[_line][1]))
			_line += 1
	elif not friend.is_moving:
		var spot: Transform3D = Transform3D(Basis(Vector3.UP, friend.rotation.y), on_ground([PARKING])[0])
		friend.dismount(spot)
		narrator.say(SPEAKER, "FR_PARK")
		_enter(Phase.SHOPPING)


func _shopping(team: Array[Player]) -> void:
	var counter: Vector3 = RiversideKit.to_world(COUNTER)
	var at_counter: bool = team.any(func(player: Player) -> bool: return player.global_position.distance_to(counter) < 3.5)
	if phase_time < 3.0 or not (at_counter or phase_time >= SHOP_SECONDS):
		return
	var door: Door = _level.get_node(DOOR_PATH) as Door
	door.swing(true, friend.global_position)
	friend.start(on_ground(WAY_IN), WALK_SPEED)
	_enter(Phase.GOING_IN)


func _going_in() -> void:
	var door: Door = _level.get_node(DOOR_PATH) as Door
	# The door opens ahead of him whoever closed it meanwhile.
	if friend.remaining() < 4.0 and not door.is_open:
		door.swing(true, friend.global_position)
	if friend.is_moving:
		return
	var inside: bool = Graybox.players(get_tree()).any(
		func(player: Player) -> bool: return is_in_toilet(player.global_position))
	if inside:
		if phase_time - _busy_clock > 8.0:
			_busy_clock = phase_time
			narrator.say(SPEAKER, "FR_BUSY")
		return
	door.swing(false, friend.global_position)
	door.lock(true)
	_enter(Phase.INSIDE)


## What he saw stays with him: the others only hear him shout and watch him run for the bikes. The door is
## left standing open.
func _scare() -> void:
	var door: Door = _level.get_node(DOOR_PATH) as Door
	narrator.cue("hurt", friend.global_position + Vector3.UP * 1.4, 2.0, 1.5, 60.0, 1.6)
	door.lock(false)
	door.swing(true, friend.global_position, Door.SLAM_SECONDS)
	var way: PackedVector3Array = on_ground(WAY_IN)
	way.reverse()
	friend.start(way, FLEE_SPEED)
	narrator.say(SPEAKER, "FR_OUT_1")
	_enter(Phase.COMING_OUT)


func _leave() -> void:
	narrator.say(SPEAKER, "FR_GO")
	_enter(Phase.LEAVE)


static func is_in_toilet(world: Vector3) -> bool:
	var local: Vector3 = Transform3D(Basis(Vector3.UP, RiversideKit.TURN), RiversideKit.OFFSET).affine_inverse() * world
	return TOILET.has_point(Vector2(local.x, local.z))


## A way laid onto the floor under it, a point every metre and a half. `points` are model coordinates unless
## `local` is false.
func on_ground(points: PackedVector3Array, local: bool = true) -> PackedVector3Array:
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	var out: PackedVector3Array = []
	for index: int in points.size():
		var here: Vector3 = RiversideKit.to_world(points[index]) if local else points[index]
		var last: bool = index == points.size() - 1
		var next: Vector3 = here if last else (RiversideKit.to_world(points[index + 1]) if local else points[index + 1])
		var steps: int = 1 if last else maxi(ceili(here.distance_to(next) / 1.5), 1)
		for step: int in steps:
			var at: Vector3 = here.lerp(next, float(step) / steps)
			# From just above the head, so that a ceiling is never taken for the floor.
			var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				at + Vector3.UP * 1.2, at + Vector3.DOWN * 3.0, 1)
			if friend != null and friend.has_node(^"Solid"):
				query.exclude = [(friend.get_node(^"Solid") as AnimatableBody3D).get_rid()]
			var hit: Dictionary = space.intersect_ray(query)
			out.append(hit["position"] as Vector3 if not hit.is_empty() else at)
	return out
