class_name SeamlessCut
extends Node
## One level turns into the next under the feet of the team without a loading screen (docs/MAP_EDGES.md): the field of the
## steppe into the corn of the farm. The picture goes black on every peer (`close`) while they still ride; only then is
## the next level (read long before, LevelLoader.preload_level) built, everybody put in place, and its first slow
## pictures drawn; when they come evenly the black lifts (`open`), and whoever rode rolls on at a bike's own speed.
## Everybody keeps the place in the team and the look; the sky keeps its turn and the wind goes on. Main owns it; places
## are the host's decision.
##
## The old level names the way the team walks out (`exit_travel`). In the new one the team comes out of nowhere behind
## its spawn point, which looks along -Z as every spawn does.

## Into the black, and out of it again (seconds).
const CLOSE_SECONDS: float = 0.9
const OPEN_SECONDS: float = 1.1
## The black lifts when so many pictures in a row took no longer than this (ms), or after so many seconds of them.
const CALM_FRAMES: int = 12
const CALM_MS: float = 34.0
const CALM_LIMIT: float = 4.0
## Nobody comes out of it faster than this: no speed is left over from the old level (m/s).
const ROLLS_ON: float = 4.0
## The middle of the team comes out this far behind the spawn point.
const BEHIND_SPAWN: float = 3.0
## Who was farther off than this from the middle of the team (to a side, ahead or behind) is brought nearer.
const ACROSS: float = 3.5
const ALONG: float = 1.8
const ELBOW_ROOM: float = 0.9
## She is still behind them: heard so many seconds after, so far back.
const COW_AFTER: float = 1.6
const COW_BEHIND: float = 16.0
const COW_SOUND: String = "ai:cow_growl"
## The first checkpoint of the new level counts this much later: its message would tell that something has changed. By
## then nobody may stand on it any more, so it is reached for them.
const SAVE_AFTER: float = 5.0
const FIRST_CHECKPOINT: NodePath = ^"Checkpoint0"
const AMBIENCE: NodePath = ^"RiversideAmbience"

## From `leave` until the black begins to lift.
var is_covering: bool = false

var _screen: SubViewportContainer
var _black: ColorRect
var _tween: Tween
## Where the team walked to in the old level (yaw).
var _heading: float = 0.0
## The own body of this peer.
var _turned: float = 0.0
var _pitch: float = 0.0
## Host: by peer, the place in the team: x to the right, y ahead (metres).
var _places: Dictionary[int, Vector2] = {}
## Host: by peer, the speed of those who were riding, and which way they rode (from the way out).
var _riding: Dictionary[int, float] = {}
var _rode: Dictionary[int, float] = {}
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


## The place in the team of everyone, from where they are: x to the right of the way, y along it.
static func places_of(at: Dictionary[int, Vector3], heading: float) -> Dictionary[int, Vector2]:
	var middle: Vector3 = Vector3.ZERO
	for peer: int in at:
		middle += at[peer] / at.size()
	var found: Dictionary[int, Vector2] = {}
	var peers: Array[int] = at.keys()
	peers.sort()
	for peer: int in peers:
		var off: Vector3 = (at[peer] - middle).rotated(Vector3.UP, -heading)
		var place: Vector2 = Vector2(clampf(off.x, -ACROSS, ACROSS), clampf(-off.z, -ALONG, ALONG))
		# Those brought nearer may meet: the next one steps aside.
		var tries: int = 0
		while tries < 8 and found.values().any(func(other: Vector2) -> bool: return other.distance_to(place) < ELBOW_ROOM):
			tries += 1
			place.x = wrapf(place.x + ELBOW_ROOM, -ACROSS, ACROSS)
		found[peer] = place
	return found


## Every peer: the picture goes black while the old level still plays. Takes CLOSE_SECONDS.
func close() -> void:
	_black.visible = true
	_fade_to(1.0, CLOSE_SECONDS)


## Every peer: the old level is about to go, behind the black.
func leave(level: Node) -> void:
	is_covering = true
	var travel: Vector3 = level.get(&"exit_travel") if level != null and level.get(&"exit_travel") is Vector3 else Vector3.FORWARD
	_heading = atan2(-travel.x, -travel.z)
	_black.visible = true
	_fade_to(1.0, 0.0)
	_keep_sounds(level)
	var at: Dictionary[int, Vector3] = {}
	for player: Player in _players():
		if player.is_multiplayer_authority():
			_turned = wrapf(player.rotation.y - _heading, -PI, PI)
			_pitch = player.get_pitch()
		if not player.is_dead:
			at[player.get_multiplayer_authority()] = player.global_position
	_places = places_of(at, _heading)
	_riding.clear()
	for peer: int in at:
		var ride: Vehicle = Vehicle.of_peer(peer, get_tree())
		if ride != null and ride.kind == Vehicle.Kind.BIKE and ride.driver() == peer:
			_riding[peer] = absf(ride.speed)
			_rode[peer] = wrapf(ride.rotation.y - _heading, -PI, PI)


## Every peer: the new level stands.
func arrive(level: Node) -> void:
	var sky: WorldEnvironment = level.get_node_or_null(^"Sky") as WorldEnvironment
	if sky != null and sky.environment != null:
		sky.environment.sky_rotation.y = -_heading
	var moon: Node3D = level.get_node_or_null(^"Moon") as Node3D
	if moon != null:
		moon.rotate_y(-_heading)
	_hand_over_sounds(level)


## Host: everybody to the place in the team in the new level. False when this is an ordinary change of level.
func place_team(level: Node3D, spawn: Vector3) -> bool:
	if not is_covering:
		return false
	for player: Player in _players():
		var peer: int = player.get_multiplayer_authority()
		var place: Vector2 = _places.get(peer, Vector2(0.0, -ALONG))
		var at: Vector3 = _on_ground(level, spawn + Vector3(place.x, 0.0, BEHIND_SPAWN - place.y))
		player.respawn.rpc_id(peer, at)
		_go_on.rpc_id(peer)
		if _riding.has(peer):
			_back_in_the_saddle(level, player, at, _rode.get(peer, 0.0))
	if CheckpointService.current != null:
		CheckpointService.current.quiet_for(SAVE_AFTER - 0.5)
	_follow_up(level, spawn)
	return true


## Host: a rider sits, at rest until the black lifts, on one of the new level's own bikes (named Bike0, Bike1...), if it
## has a free one.
func _back_in_the_saddle(level: Node3D, player: Player, at: Vector3, yaw: float) -> void:
	for index: int in 8:
		var bike: Vehicle = level.get_node_or_null("Bike%d" % index) as Vehicle
		if bike == null:
			return
		if bike.driver() != 0 or bike.is_wrecked or bike.is_pushed():
			continue
		bike.rotation.y = yaw
		bike.return_to(at + Vector3.UP * 0.1)
		bike.seat(player)
		return


## Every peer: the new level is there and everybody is in place. Waits until its pictures come evenly, then the black
## lifts and this peer's own bike rolls on. False when the session ended or another level was asked for meanwhile.
func open() -> bool:
	if not is_covering:
		# Closed for a level that never came.
		if _black.visible:
			_fade_to(0.0, OPEN_SECONDS)
		return true
	var waited: float = 0.0
	var calm: int = 0
	var last: int = Time.get_ticks_usec()
	while calm < CALM_FRAMES and waited < CALM_LIMIT:
		await get_tree().process_frame
		if not is_covering:
			return false
		var took: float = (Time.get_ticks_usec() - last) / 1000.0
		last += int(took * 1000.0)
		waited += took / 1000.0
		calm = calm + 1 if took <= CALM_MS else 0
	is_covering = false
	_roll_on()
	_fade_to(0.0, OPEN_SECONDS)
	return true


## The own bike goes on as it went, never faster than a bike goes at an easy pace.
func _roll_on() -> void:
	var me: int = multiplayer.get_unique_id()
	var ride: Vehicle = Vehicle.of_peer(me, get_tree())
	if ride != null and ride.driver() == me and _riding.has(me):
		ride.speed = minf(_riding[me], ROLLS_ON)


## The session is over in the middle of it.
func abandon() -> void:
	is_covering = false
	_fade_to(0.0, 0.0)
	_drop_sounds()


## The owner of a body: the same look, no speed left over.
@rpc("authority", "call_local", "reliable")
func _go_on() -> void:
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
	var hit: Dictionary = level.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.0, at + Vector3.DOWN * 4.0, 1))
	return (hit["position"] as Vector3) + Vector3.UP * 0.05 if not hit.is_empty() else at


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
