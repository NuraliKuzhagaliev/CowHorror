class_name SeamlessCut
extends Node
## One level turns into the next under the wheels of the team, and nobody sees it (docs/MAP_EDGES.md): the corn of the
## steppe goes on as the corn of the farm. The next level is read long before (LevelLoader.preload_level) and its big model
## is made ready meanwhile (FarmsteadKit.prepare). At the cut every peer puts everybody it sees to the same place in the new
## level at once and lets them glide on as fast as they went, until the host has seated them there; then they ride on.
## Only when somebody's computer has not read the next level in time does the picture go black (`close`).
## Main owns it; places are the host's decision.
##
## The old level names the way the team leaves (`exit_travel`) and the point of it that is the new level's spawn point
## (`exit_point`; without one the middle of the team). The spawn looks along -Z as every spawn does.

## Into the black, and out of it again (seconds): only for a level that is late.
const CLOSE_SECONDS: float = 0.9
const OPEN_SECONDS: float = 1.1
## Nobody glides longer than this, and nobody waits longer for the host's word.
const GLIDE_LIMIT: float = 2.0
const PLACED_LIMIT: float = 6.0
## Without an exit point the middle of the team comes out this far behind the spawn point.
const BEHIND_SPAWN: float = 3.0
## Who was farther off than this from the middle of the way (to a side, ahead or behind) is brought nearer.
const ACROSS: float = 3.5
const ALONG: float = 1.8
const AHEAD_OF_EXIT: float = 25.0
const BEHIND_EXIT: float = 7.0
const ELBOW_ROOM: float = 0.9
## A spawn point hangs so far over the ground.
const SPAWN_LIFT: float = 0.3
## She is still behind them: heard so many seconds after, so far back.
const COW_AFTER: float = 1.6
const COW_BEHIND: float = 16.0
## The change takes a fifth of a second: a bump of the ground in the same moment.
const JOLT: float = 0.12
const COW_SOUND: String = "ai:cow_growl"
## The first checkpoint of the new level counts this much later: its message would tell that something has changed. By
## then nobody may stand on it any more, so it is reached for them.
const SAVE_AFTER: float = 5.0
const FIRST_CHECKPOINT: NodePath = ^"Checkpoint0"
const AMBIENCE: NodePath = ^"RiversideAmbience"


## Somebody on the way from one level into the other, as this peer sees them.
class Traveller:
	extends RefCounted
	var player: Player
	## x to the right of the way, y along it (metres).
	var place: Vector2
	## In the new level: on the ground, and how high over it the body is.
	var ground: Vector3
	var lift: float = 0.0
	## Level speed in the new level (m/s).
	var pace: Vector3
	var yaw: float = 0.0
	var is_riding: bool = false
	var speed: float = 0.0
	var ride_yaw: float = 0.0
	## The bike from the body, in the new level.
	var ride_from_body: Vector3
	var ride: Vehicle


## True on this peer while a level is being changed under the team: what can be built a moment later may wait.
static var is_crossing: bool = false

## From `leave` until the team rides on in the new level.
var is_covering: bool = false

var _screen: SubViewportContainer
var _black: ColorRect
var _tween: Tween
## Where the team walked to in the old level (yaw).
var _heading: float = 0.0
## The own body of this peer.
var _turned: float = 0.0
var _pitch: float = 0.0
var _team: Dictionary[int, Traveller] = {}
var _level: Node3D
var _glided: float = 0.0
var _has_exit: bool = false
## The host has said where everybody is.
var _is_placed: bool = false
var _loops: Array[AudioStreamPlayer] = []


static func create(screen: SubViewportContainer) -> SeamlessCut:
	var cut: SeamlessCut = SeamlessCut.new()
	cut.name = "SeamlessCut"
	cut._screen = screen
	return cut


## Straight above the picture of the world and below the interface.
func _ready() -> void:
	_black = ColorRect.new()
	_black.name = "Cover"
	_black.color = Color(0.0, 0.0, 0.0, 0.0)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.visible = false
	_screen.add_sibling.call_deferred(_black)


## The place in the team of everyone, from where they are: x to the right of the way, y along it, from the middle of the
## team, or from `origin` if there is one.
static func places_of(at: Dictionary[int, Vector3], heading: float, origin: Variant = null) -> Dictionary[int, Vector2]:
	var middle: Vector3 = Vector3.ZERO
	for peer: int in at:
		middle += at[peer] / at.size()
	var behind: float = ALONG
	var ahead: float = ALONG
	if origin is Vector3:
		middle = origin as Vector3
		behind = BEHIND_EXIT
		ahead = AHEAD_OF_EXIT
	var found: Dictionary[int, Vector2] = {}
	var peers: Array[int] = at.keys()
	peers.sort()
	for peer: int in peers:
		var off: Vector3 = (at[peer] - middle).rotated(Vector3.UP, -heading)
		var place: Vector2 = Vector2(clampf(off.x, -ACROSS, ACROSS), clampf(-off.z, -behind, ahead))
		# Those brought nearer may meet: the next one steps aside.
		var tries: int = 0
		while tries < 8 and found.values().any(func(other: Vector2) -> bool: return other.distance_to(place) < ELBOW_ROOM):
			tries += 1
			place.x = wrapf(place.x + ELBOW_ROOM, -ACROSS, ACROSS)
		found[peer] = place
	return found


## Every peer: the next level is late, so the picture goes black while the old one still plays.
func close() -> void:
	_black.visible = true
	_fade_to(1.0, CLOSE_SECONDS)


## Every peer: the old level is about to go.
func leave(level: Node) -> void:
	is_covering = true
	is_crossing = true
	_is_placed = false
	_glided = 0.0
	_level = null
	var travel: Vector3 = level.get(&"exit_travel") if level != null and level.get(&"exit_travel") is Vector3 else Vector3.FORWARD
	_heading = atan2(-travel.x, -travel.z)
	_keep_sounds(level)
	_team.clear()
	var at: Dictionary[int, Vector3] = {}
	for player: Player in _players():
		if player.is_multiplayer_authority():
			_turned = wrapf(player.rotation.y - _heading, -PI, PI)
			_pitch = player.get_pitch()
		if not player.is_dead:
			at[player.get_multiplayer_authority()] = player.global_position
			_team[player.get_multiplayer_authority()] = _traveller(player, level as Node3D)
	var origin: Variant = level.get(&"exit_point") if level != null else null
	_has_exit = origin is Vector3
	var places: Dictionary[int, Vector2] = places_of(at, _heading, origin)
	for peer: int in _team:
		_team[peer].place = places[peer]


func _traveller(player: Player, level: Node3D) -> Traveller:
	var one: Traveller = Traveller.new()
	one.player = player
	one.yaw = wrapf(player.rotation.y - _heading, -PI, PI)
	one.lift = maxf(player.global_position.y - _on_ground(level, player.global_position).y, 0.0) if level != null else 0.0
	var moving: Vector3 = player.velocity
	var ride: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree())
	if ride != null and ride.kind == Vehicle.Kind.BIKE and ride.driver() == player.get_multiplayer_authority():
		one.is_riding = true
		one.speed = ride.speed
		one.ride_yaw = wrapf(ride.rotation.y - _heading, -PI, PI)
		one.ride_from_body = (ride.global_position - player.global_position).rotated(Vector3.UP, -_heading)
		moving = -ride.global_basis.z * ride.speed
	one.pace = (moving * Vector3(1.0, 0.0, 1.0)).rotated(Vector3.UP, -_heading)
	return one


## Every peer: the new level stands. The team is in it in the very same picture.
func arrive(level: Node) -> void:
	var sky: WorldEnvironment = level.get_node_or_null(^"Sky") as WorldEnvironment
	if sky != null and sky.environment != null:
		sky.environment.sky_rotation.y = -_heading
	var moon: Node3D = level.get_node_or_null(^"Moon") as Node3D
	if moon != null:
		moon.rotate_y(-_heading)
	_hand_over_sounds(level)
	_level = level as Node3D
	var spawn: Vector3 = level.get(&"spawn_point") if level.get(&"spawn_point") is Vector3 else Vector3.ZERO
	_put_at(spawn)
	_give_bikes()
	_show_team()
	for one: Traveller in _team.values():
		if is_instance_valid(one.player) and one.player.is_multiplayer_authority():
			one.player.shake(JOLT)


func _put_at(spawn: Vector3) -> void:
	for peer: int in _team:
		var one: Traveller = _team[peer]
		one.ground = spawn + Vector3(one.place.x, -SPAWN_LIFT, (0.0 if _has_exit else BEHIND_SPAWN) - one.place.y)


## The bikes of the new level (Bike0, Bike1...) go to the riders in the order of their numbers, on every peer alike. They
## stand still until the team rides on.
func _give_bikes() -> void:
	var riders: Array[int] = _team.keys().filter(func(peer: int) -> bool: return _team[peer].is_riding)
	riders.sort()
	for index: int in riders.size():
		var bike: Vehicle = _level.get_node_or_null("Bike%d" % index) as Vehicle
		_team[riders[index]].ride = bike
		if bike != null:
			bike.process_mode = Node.PROCESS_MODE_DISABLED


func _process(delta: float) -> void:
	if not is_covering or not is_instance_valid(_level):
		return
	if _glided < GLIDE_LIMIT:
		_glided += delta
		for peer: int in _team:
			_team[peer].ground += _team[peer].pace * delta
	_show_team()


## Everybody where they have glided to, a hand's breadth over the ground they rode on or on it as before.
func _show_team() -> void:
	for peer: int in _team:
		var one: Traveller = _team[peer]
		if not is_instance_valid(one.player):
			continue
		one.ground.y = _on_ground(_level, one.ground).y
		one.player.global_position = one.ground + Vector3.UP * one.lift
		one.player.rotation.y = _turned if one.player.is_multiplayer_authority() else one.yaw
		one.player.reset_physics_interpolation()
		if is_instance_valid(one.ride):
			one.ride.global_position = one.player.global_position + one.ride_from_body
			one.ride.rotation.y = one.ride_yaw
			one.ride.reset_physics_interpolation()


## Host: everybody gets their place in the new level. False when this is an ordinary change of level.
func place_team(level: Node3D, spawn: Vector3) -> bool:
	if not is_covering:
		return false
	for player: Player in _players():
		var peer: int = player.get_multiplayer_authority()
		var one: Traveller = _team.get(peer)
		var at: Vector3 = _on_ground(level, spawn + Vector3(0.0, 0.0, BEHIND_SPAWN + ALONG))
		if one != null:
			at = one.ground
		Arrivals.send(player, at)
		_go_on.rpc_id(peer)
		if one != null and one.is_riding and is_instance_valid(one.ride):
			one.ride.rotation.y = one.ride_yaw
			one.ride.return_to(at + Vector3.UP * 0.1)
			one.ride.seat(player)
	if CheckpointService.current != null:
		CheckpointService.current.quiet_for(SAVE_AFTER - 0.5)
	_follow_up(level, spawn)
	return true


## Every peer: the new level is there. As soon as the host has said where everybody is, they ride on by themselves. False
## when the session ended or another level was asked for meanwhile.
func open() -> bool:
	if is_covering:
		var until: int = Time.get_ticks_msec() + int(PLACED_LIMIT * 1000.0)
		while not _is_placed and Time.get_ticks_msec() < until:
			await get_tree().process_frame
			if not is_covering:
				return false
		is_covering = false
		is_crossing = false
		_ride_on()
	if _black.visible:
		_fade_to(0.0, OPEN_SECONDS)
	return true


## From the glide back to their own legs and wheels, as fast as they were (a bike of the new level never faster than it goes).
func _ride_on() -> void:
	var me: int = multiplayer.get_unique_id()
	for peer: int in _team:
		var one: Traveller = _team[peer]
		if is_instance_valid(one.ride):
			one.ride.process_mode = Node.PROCESS_MODE_INHERIT
			if peer == me and one.ride.driver() == me:
				one.ride.speed = clampf(one.speed, -one.ride.max_speed, one.ride.max_speed)
		elif peer == me and is_instance_valid(one.player):
			one.player.velocity = one.pace
	_team.clear()
	_level = null


## The session is over in the middle of it.
func abandon() -> void:
	is_covering = false
	is_crossing = false
	_team.clear()
	_level = null
	_fade_to(0.0, 0.0)
	_drop_sounds()


## The owner of a body: the same look, and the host knows where they are.
@rpc("authority", "call_local", "reliable")
func _go_on() -> void:
	_is_placed = true
	for player: Player in _players():
		if player.is_multiplayer_authority():
			player.rotation.y = _turned
			player.set_pitch(_pitch)
			player.velocity = Vector3.ZERO
			player.reset_physics_interpolation()


func _follow_up(level: Node3D, spawn: Vector3) -> void:
	await get_tree().create_timer(COW_AFTER).timeout
	if not is_instance_valid(level) or not level.is_inside_tree():
		return
	var narrator: StoryNarrator = level.get(&"narrator") as StoryNarrator
	if narrator != null:
		narrator.cue(COW_SOUND, spawn + Vector3(0.0, 1.4, BEHIND_SPAWN + COW_BEHIND), 2.0, 0.95, 90.0)
	await get_tree().create_timer(SAVE_AFTER - COW_AFTER).timeout
	if not is_instance_valid(level) or not level.is_inside_tree():
		return
	var first: Checkpoint = level.get_node_or_null(FIRST_CHECKPOINT) as Checkpoint
	var service: CheckpointService = CheckpointService.current
	if first != null and service != null and service.last.is_empty():
		service.reach(level, first.checkpoint_id, spawn, first.level_index)


func _on_ground(level: Node3D, at: Vector3) -> Vector3:
	var bodies: Array[RID] = []
	for group: StringName in [&"players", &"vehicles"] as Array[StringName]:
		for node: Node in get_tree().get_nodes_in_group(group):
			if node is CollisionObject3D:
				bodies.append((node as CollisionObject3D).get_rid())
	var hit: Dictionary = level.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.0, at + Vector3.DOWN * 4.0, 1, bodies))
	return hit["position"] as Vector3 if not hit.is_empty() else at


# ---- what is seen and heard meanwhile ------------------------------------------------------------------

func _fade_to(alpha: float, seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	if seconds <= 0.0:
		_black.color.a = alpha
		_black.visible = alpha > 0.0
		return
	_tween = create_tween()
	_tween.tween_property(_black, ^"color:a", alpha, seconds)
	if alpha <= 0.0:
		_tween.tween_callback(func() -> void: _black.visible = false)


## The wind of the old level goes on while there is no level.
func _keep_sounds(level: Node) -> void:
	_drop_sounds()
	var ambience: Node = level.get_node_or_null(AMBIENCE) if level != null else null
	if ambience == null:
		return
	for node: Node in ambience.get_children():
		var loop: AudioStreamPlayer = node as AudioStreamPlayer
		if loop == null or not loop.playing:
			continue
		var copy: AudioStreamPlayer = AudioStreamPlayer.new()
		copy.name = loop.name
		copy.stream = loop.stream
		copy.bus = loop.bus
		copy.volume_db = loop.volume_db
		copy.pitch_scale = loop.pitch_scale
		add_child(copy)
		copy.play(loop.get_playback_position())
		_loops.append(copy)


## The new level's own loops begin where those are, as loud.
func _hand_over_sounds(level: Node) -> void:
	var ambience: Node = level.get_node_or_null(AMBIENCE)
	for copy: AudioStreamPlayer in _loops:
		var loop: AudioStreamPlayer = ambience.get_node_or_null(NodePath(copy.name)) as AudioStreamPlayer if ambience != null else null
		if loop != null:
			loop.volume_db = copy.volume_db
			loop.play(copy.get_playback_position())
	_drop_sounds()


func _drop_sounds() -> void:
	for copy: AudioStreamPlayer in _loops:
		copy.queue_free()
	_loops.clear()


func _players() -> Array[Player]:
	var found: Array[Player] = []
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and player.multiplayer == multiplayer:
			found.append(player)
	return found
