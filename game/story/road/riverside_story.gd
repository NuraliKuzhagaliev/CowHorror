class_name RiversideStory
extends Node
## Chapter 1 on the new riverside maps, the host's side (docs/story/SCRIPT_2026-12-16.md), as far as it is built:
## the ride with the friend, the petrol station, and the scare in the toilet that only he sees.

enum Phase {
	GATHER, RIDE, FAR_RIDE, SHOPPING, TO_DOOR, AT_DOOR, GOING_IN, INSIDE, COMING_OUT, CHECK, LEAVE,
	TO_BRIDGE, CROSSING, TO_TREE, AT_TREE, BEHIND_TREE, SILENCE, FIND, TAPE, TAKEN,
}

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
## Where the senior man stands behind the counter (model coordinates), turned to the customer's side of it.
const CASHIER_AT: Vector3 = Vector3(1581.76, 9.19, -100.02)
const CASHIER_YAW: float = -0.147
## The toilet room in model coordinates (x and z).
const TOILET: Rect2 = Rect2(1580.35, -106.6, 5.95, 5.45)
## Back to the bridge, over it on foot, and on to the lone tree (model coordinates).
const ROUTE_BACK: PackedVector3Array = [
	Vector3(1565.5, 9.2, -96.0), Vector3(1560.0, 9.4, -80.0), Vector3(1553.2, 9.6, -58.2), Vector3(1530.0, 9.6, -59.0),
	Vector3(1505.9, 9.6, -59.0),
]
const ROUTE_OVER: PackedVector3Array = [
	Vector3(1505.9, 9.6, -59.0), Vector3(1505.9, 10.4, -41.0), Vector3(1506.0, 10.8, -24.8), Vector3(1506.0, 10.7, -20.0),
	Vector3(1503.9, 9.6, -3.9), Vector3(1503.0, 9.0, 3.0), Vector3(1495.9, 5.3, 24.6), Vector3(1492.4, 0.1, 51.2),
]
const ROUTE_ROAD: PackedVector3Array = [
	Vector3(1492.4, 0.1, 51.2), Vector3(1521.7, 0.1, 55.5), Vector3(1600.0, 0.1, 66.0), Vector3(1691.2, 0.1, 76.8),
	Vector3(1745.6, 0.1, 82.3),
]
const ROUTE_TREE: PackedVector3Array = [Vector3(1745.6, 0.1, 82.3), Vector3(1748.0, 0.1, 94.0), Vector3(1751.6, 0.8, 101.8)]
const WAIT_SPOT: Vector3 = Vector3(1745.6, 0.1, 82.3)
const PUSH_SPEED: float = 1.5
## After the station he sets off this long after the last words, so nobody is left putting their bike away.
const LEAVE_SECONDS: float = 5.0
## Somebody has to be this near before he goes on to the next thing.
const NEAR_TEAM: float = 18.0
## He waits on the bridge when the last one is this far behind (metres along the way).
## Leading, he stands when somebody is this far behind and goes on when they are this near (metres of the way).
const WAIT_AT: float = 16.0
const GO_AT: float = 10.0
const HURRY_EVERY: float = 11.0
## Going with the team he stays this little way in front of the foremost (so no bike ever rolls into him), and may
## go a little faster than a bike to get there.
const KEEP_AHEAD: float = 4.5
const CATCH_GAIN: float = 3.0
const CATCH_UP: float = 1.2
## On the last stretch he never crawls slower than this: easing off all the way he would never quite arrive.
const ARRIVE_SPEED: float = 1.5
## Somebody this near the end of the way (metres, flat) has arrived there: he finishes it and waits for them.
const ARRIVE_NEAR: float = 25.0
## The toilet door (model coordinates): he reaches for it, then it swings.
const WC_DOOR: Vector3 = Vector3(1580.45, 10.2, -102.8)
const REACH_SECONDS: float = 0.7
const OPEN_AFTER: float = 1.4
## The moment he stands frozen in the doorway before he runs.
const FRIGHT_SECONDS: float = 0.5
## After the recording, this long until somebody looks back up the road.
const LOOK_BACK_SECONDS: float = 6.0
## Behind the tree: silence, the whistle, the cry.
const SILENCE_SECONDS: float = 12.0
const DOOR_PATH: NodePath = ^"RiversideFar/DoorWc"

var phase: Phase = Phase.GATHER
var phase_time: float = 0.0
## Seconds he stays inside; tests shorten it.
var inside_seconds: float = INSIDE_SECONDS

var friend: RoadFriend
var narrator: StoryNarrator
var clues: RoadClues
var chase: RoadChase
var cashier: CashierNpc
## Seconds of silence behind the tree; tests shorten it.
var silence_seconds: float = SILENCE_SECONDS

var _level: Node3D
var _line: int = 0
var _route: PackedVector3Array
var _busy_clock: float = -100.0
var _cue: int = 0
var _holding: bool = false
var _hurry_clock: float = 0.0


static func create(level: Node3D) -> RiversideStory:
	var story: RiversideStory = RiversideStory.new()
	story.name = "Story"
	story._level = level
	story.narrator = StoryNarrator.new()
	story.narrator.name = "Narrator"
	level.add_child(story.narrator)
	story.friend = RoadFriend.new()
	story.friend.name = "Friend"
	story.friend.position = RiversideKit.ROUTE[0]
	story.friend.rotation.y = PathWalker.yaw_of(RiversideKit.ROUTE[1] - RiversideKit.ROUTE[0])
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
	RoadScenes.register()
	clues = RoadClues.create(_level)
	clues.camera_taken.connect(_on_camera_taken)
	chase = RoadChase.create(_level, narrator)
	var station: Node3D = _level.get_node(^"RiversideFar") as Node3D
	(station.find_child("npc_cashier_placeholder", true, false) as Node3D).visible = false
	cashier = CashierNpc.create(station, narrator, CASHIER_AT, CASHIER_YAW)
	cashier.take_register(station)


func _on_peer(peer_id: int) -> void:
	if multiplayer.is_server():
		friend.send_state(peer_id)
		clues.send_state(peer_id)
		_apply_hidden.rpc_id(peer_id, not friend.visible)


func _physics_process(delta: float) -> void:
	tick(delta)


## Host: one step of the story. With nobody in the world nothing moves.
func tick(delta: float) -> void:
	var team: Array[Player] = Graybox.players(get_tree())
	if not multiplayer.is_server() or team.is_empty():
		return
	phase_time += delta
	match phase:
		Phase.GATHER:
			_gather(team, delta)
		Phase.RIDE:
			_ride(team, delta)
		Phase.FAR_RIDE:
			_far_ride(team, delta)
		Phase.SHOPPING:
			_shopping(team)
		Phase.TO_DOOR:
			if not friend.is_moving:
				_enter(Phase.AT_DOOR)
		Phase.AT_DOOR:
			_at_door()
		Phase.GOING_IN:
			_going_in()
		Phase.INSIDE:
			if phase_time >= inside_seconds:
				_scare()
		Phase.COMING_OUT:
			if friend.speed <= 0.0:
				if phase_time >= FRIGHT_SECONDS:
					friend.speed = FLEE_SPEED
			elif not friend.is_moving:
				narrator.say(SPEAKER, "FR_OUT_2")
				_enter(Phase.CHECK)
		Phase.CHECK:
			if team.any(func(player: Player) -> bool: return is_in_toilet(player.global_position)) and phase_time > 2.0:
				narrator.player_line("FR_NOTHING", friend.global_position)
				_leave()
			elif phase_time > CHECK_TIMEOUT:
				_leave()
		Phase.LEAVE:
			if phase_time >= LEAVE_SECONDS:
				friend.mount()
				_go(ROUTE_BACK, RIDE_SPEED, Phase.TO_BRIDGE)
		Phase.TO_BRIDGE:
			_follow(team, delta, RIDE_SPEED)
			if not friend.is_moving and _all_within(team, friend.global_position, NEAR_TEAM):
				friend.walk_bike(true)
				narrator.say(SPEAKER, "FR_WALK")
				_go(ROUTE_OVER, PUSH_SPEED, Phase.CROSSING)
		Phase.CROSSING:
			_follow(team, delta, PUSH_SPEED)
			if not friend.is_moving:
				friend.mount()
				narrator.say(SPEAKER, "FR_ON")
				_go(ROUTE_ROAD, RIDE_SPEED, Phase.TO_TREE)
		Phase.TO_TREE:
			_follow(team, delta, RIDE_SPEED)
			if not friend.is_moving and _all_within(team, friend.global_position, NEAR_TEAM):
				friend.dismount(Transform3D(Basis(Vector3.UP, friend.rotation.y), friend.global_position + friend.global_basis.x))
				narrator.say(SPEAKER, "FR_TREE")
				_enter(Phase.AT_TREE)
		Phase.AT_TREE:
			if phase_time >= 4.0:
				_go(ROUTE_TREE, WALK_SPEED, Phase.BEHIND_TREE)
		Phase.BEHIND_TREE:
			if not friend.is_moving:
				_apply_hidden.rpc(true)
				_cue = 0
				_enter(Phase.SILENCE)
		Phase.SILENCE:
			_silence()
		Phase.TAKEN:
			if phase_time >= LOOK_BACK_SECONDS and chase.stage == RoadChase.Stage.IDLE:
				chase.begin()


## The level moved everyone to the second location.
func on_time_skip() -> void:
	if not multiplayer.is_server():
		return
	_route = on_ground(ROUTE_FAR)
	friend.mount()
	friend.start(_route, 0.0)
	_enter(Phase.FAR_RIDE)
	narrator.say(SPEAKER, "FR_FAR_1")


func _enter(next: Phase) -> void:
	phase = next
	phase_time = 0.0
	_holding = false
	_hurry_clock = 0.0


## The chapter starts with him waiting by the bikes: nobody rides off until everybody is in a saddle.
func _gather(team: Array[Player], delta: float) -> void:
	if _line == 0 and phase_time >= 1.0:
		_line = 1
		narrator.say(SPEAKER, "FR_GATHER")
	var ready: bool = team.all(
		func(player: Player) -> bool: return Vehicle.of_peer(player.get_multiplayer_authority(), get_tree()) != null)
	if ready and phase_time >= 3.0:
		narrator.say(SPEAKER, "FR_START")
		_line = 0
		_go(RiversideKit.ROUTE, RIDE_SPEED, Phase.RIDE, false)
	elif phase_time > HURRY_EVERY:
		_nag(delta)


## The first evening: he leads, and stands for whoever falls behind.
func _ride(team: Array[Player], delta: float) -> void:
	var behind: float = _furthest_behind(team)
	_holding = behind > (GO_AT if _holding else WAIT_AT)
	if _holding:
		friend.speed = 0.0
		_nag(delta)
	else:
		friend.speed = PathWalker.follow_speed(behind, RIDE_SPEED, WAIT_SPEED, LAG_FROM, LAG_SPAN)
	while _line < RIDE_LINES.size() and friend.distance >= float(RIDE_LINES[_line][0]):
		narrator.say(SPEAKER, str(RIDE_LINES[_line][1]))
		_line += 1


func _far_ride(team: Array[Player], delta: float) -> void:
	_follow(team, delta, RIDE_SPEED)
	if friend.is_moving:
		return
	var spot: Transform3D = Transform3D(Basis(Vector3.UP, friend.rotation.y), on_ground([PARKING])[0])
	friend.dismount(spot)
	narrator.say(SPEAKER, "FR_PARK")
	_enter(Phase.SHOPPING)


## The second location: he goes with them, beside their pace, and is never far ahead or left behind.
func _follow(team: Array[Player], delta: float, full: float) -> void:
	var lead: float = 0.0
	var near: bool = false
	var end: Vector3 = _route[_route.size() - 1]
	var at_end: bool = false
	for player: Player in team:
		lead = maxf(lead, PathWalker.project(_route, player.global_position))
		near = near or player.global_position.distance_to(friend.global_position) < NEAR_TEAM
		at_end = at_end or Vector2(player.global_position.x - end.x, player.global_position.z - end.z).length() < ARRIVE_NEAR
	var total: float = PathWalker.length(_route)
	var finishing: bool = at_end or lead > total - 8.0
	var goal: float = total if finishing else lead + KEEP_AHEAD
	friend.speed = clampf((goal - friend.distance) * CATCH_GAIN, 0.0, full * CATCH_UP)
	if finishing and friend.is_moving:
		friend.speed = maxf(friend.speed, ARRIVE_SPEED)
	if friend.speed <= 0.0 and not near:
		_nag(delta)


func _nag(delta: float) -> void:
	_hurry_clock -= delta
	if _hurry_clock <= 0.0:
		_hurry_clock = HURRY_EVERY
		narrator.say(SPEAKER, "FR_HURRY")


## How far the one furthest behind is from him along the way; someone who has not reached its start counts from
## where they stand.
func _furthest_behind(team: Array[Player]) -> float:
	var behind: float = -INF
	for player: Player in team:
		var along: float = PathWalker.project(_route, player.global_position)
		if along <= 0.01:
			along = -Vector2(player.global_position.x - _route[0].x, player.global_position.z - _route[0].z).length()
		behind = maxf(behind, friend.distance - along)
	return behind


func _shopping(team: Array[Player]) -> void:
	var counter: Vector3 = RiversideKit.to_world(COUNTER)
	var at_counter: bool = team.any(func(player: Player) -> bool: return player.global_position.distance_to(counter) < 3.5)
	if phase_time < 3.0 or not (at_counter or phase_time >= SHOP_SECONDS):
		return
	_go(WAY_IN.slice(0, 4), WALK_SPEED, Phase.TO_DOOR)


## He takes the handle himself. With somebody already in there he waits outside and says so.
func _at_door() -> void:
	var door: Door = _level.get_node(DOOR_PATH) as Door
	var occupied: bool = Graybox.players(get_tree()).any(
		func(player: Player) -> bool: return is_in_toilet(player.global_position))
	if occupied:
		phase_time = 0.0
		_tell_busy()
		return
	if not door.is_open and phase_time >= REACH_SECONDS:
		friend.reach_for(RiversideKit.to_world(WC_DOOR))
		door.swing(true, friend.global_position)
	elif not door.is_open and phase_time > 0.0:
		friend.reach_for(RiversideKit.to_world(WC_DOOR))
	if phase_time >= OPEN_AFTER:
		friend.reach_for(Vector3.INF)
		_go(WAY_IN.slice(3), WALK_SPEED, Phase.GOING_IN)


func _tell_busy() -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - _busy_clock > 8.0:
		_busy_clock = now
		narrator.say(SPEAKER, "FR_BUSY")


func _going_in() -> void:
	var door: Door = _level.get_node(DOOR_PATH) as Door
	if friend.is_moving:
		return
	if Graybox.players(get_tree()).any(func(player: Player) -> bool: return is_in_toilet(player.global_position)):
		_tell_busy()
		return
	door.swing(false, friend.global_position)
	door.lock(true)
	_enter(Phase.INSIDE)


## What he saw stays with him: the others only hear him shout and watch him burst out and run for the bikes.
func _scare() -> void:
	var door: Door = _level.get_node(DOOR_PATH) as Door
	narrator.cue(AiSfx.file("scream_toilet"), friend.global_position + Vector3.UP * 1.4, 0.0, 1.0, 60.0)
	door.lock(false)
	door.swing(true, friend.global_position, Door.SLAM_SECONDS)
	var way: PackedVector3Array = on_ground(WAY_IN)
	way.reverse()
	friend.start(way, 0.0)
	narrator.say(SPEAKER, "FR_OUT_1")
	_enter(Phase.COMING_OUT)


## Nothing, then somebody whistling, then his cry cut short.
func _silence() -> void:
	var tree: Vector3 = RiversideKit.to_world(ROUTE_TREE[2])
	if _cue == 0 and phase_time >= silence_seconds:
		_cue = 1
		narrator.cue(RoadScenes.WHISTLE, tree + Vector3(3.0, 1.0, 0.0), 2.0, 1.0, 90.0)
	elif _cue == 1 and phase_time >= silence_seconds + 3.4:
		_cue = 2
		narrator.cue(AiSfx.file("scream_far"), tree + Vector3.UP, 4.0, 1.0, 120.0)
	elif _cue == 2 and phase_time >= silence_seconds + 5.4:
		clues.show_clues()
		narrator.player_line("FR_WHERE", tree)
		_enter(Phase.FIND)


## He is gone: nobody sees or bumps into him any more.
@rpc("authority", "call_local", "reliable")
func _apply_hidden(is_hidden: bool) -> void:
	friend.visible = not is_hidden
	if is_hidden:
		(friend.get_node(^"Solid") as AnimatableBody3D).collision_layer = 0


func _on_camera_taken(player: Player) -> void:
	if phase != Phase.FIND:
		return
	_enter(Phase.TAPE)
	narrator.player_line("FR_CAMERA", player.global_position)
	var scene: CutscenePlayer = CutscenePlayer.play_story_scene(_level, RoadScenes.TAPE)
	if scene == null:
		_tape_over()
	else:
		scene.finished.connect(func(_id: StringName, _skipped: bool) -> void: _tape_over(), CONNECT_ONE_SHOT)


func _tape_over() -> void:
	narrator.player_line("FR_TAKEN", friend.global_position)
	_enter(Phase.TAKEN)


func _go(route: PackedVector3Array, speed: float, next: Phase, local: bool = true) -> void:
	_route = on_ground(route, local)
	friend.start(_route, speed)
	_enter(next)


func _all_within(team: Array[Player], at: Vector3, reach: float) -> bool:
	return team.all(func(player: Player) -> bool: return player.global_position.distance_to(at) < reach)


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
