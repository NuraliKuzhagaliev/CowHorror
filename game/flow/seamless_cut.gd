class_name SeamlessCut
extends Node
## One level turns into the next under the feet of the team, and nobody is meant to see it (docs/MAP_EDGES.md): the
## field of the steppe into the corn of the farm. The next level is read long before (LevelLoader.preload_level). While
## it is built, the last picture stays; then it dissolves into the new one. Everybody keeps the place in the team, the
## look and the speed; the sky keeps its turn and the wind goes on. Main owns it; places are the host's decision.
##
## The old level names the way the team walks out (`exit_travel`). In the new one the team comes out of nowhere behind
## its spawn point, which looks along -Z as every spawn does.

const DISSOLVE: float = 0.5
## Somebody else's level takes longer than this: the still picture goes dark, as if a cloud had come, and waits there.
const PATIENCE: float = 0.7
const DARK: Color = Color(0.12, 0.12, 0.14)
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

## Between `leave` and `open`: the old picture hides the new level.
var is_covering: bool = false

var _screen: SubViewportContainer
var _cover: CanvasGroup
var _picture: TextureRect
var _tween: Tween
## Where the team walked to in the old level (yaw).
var _heading: float = 0.0
## The own body of this peer.
var _turned: float = 0.0
var _pitch: float = 0.0
var _velocity: Vector3 = Vector3.ZERO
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
	_cover = CanvasGroup.new()
	_cover.name = "Cover"
	_cover.visible = false
	_picture = TextureRect.new()
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cover.add_child(_picture)
	_screen.add_sibling.call_deferred(_cover)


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


## Every peer: the old level is about to go.
func leave(level: Node) -> void:
	is_covering = true
	var travel: Vector3 = level.get(&"exit_travel") if level != null and level.get(&"exit_travel") is Vector3 else Vector3.FORWARD
	_heading = atan2(-travel.x, -travel.z)
	_show_cover()
	_keep_sounds(level)
	var at: Dictionary[int, Vector3] = {}
	for player: Player in _players():
		if player.is_multiplayer_authority():
			_turned = wrapf(player.rotation.y - _heading, -PI, PI)
			_pitch = player.get_pitch()
			_velocity = player.velocity.rotated(Vector3.UP, -_heading)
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
			_back_in_the_saddle(level, player, at, _riding[peer], _rode.get(peer, 0.0))
	if CheckpointService.current != null:
		CheckpointService.current.quiet_for(SAVE_AFTER - 0.5)
	_follow_up(level, spawn)
	return true


## Host: a rider rides on, on one of the new level's own bikes (named Bike0, Bike1...), if it has a free one.
func _back_in_the_saddle(level: Node3D, player: Player, at: Vector3, speed: float, yaw: float) -> void:
	for index: int in 8:
		var bike: Vehicle = level.get_node_or_null("Bike%d" % index) as Vehicle
		if bike == null:
			return
		if bike.driver() != 0 or bike.is_wrecked or bike.is_pushed():
			continue
		bike.rotation.y = yaw
		bike.return_to(at + Vector3.UP * 0.1)
		bike.seat(player)
		bike.roll(speed)
		return


## Every peer: the new picture comes through.
func open() -> void:
	if not is_covering:
		return
	is_covering = false
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_cover, "self_modulate:a", 0.0, DISSOLVE)
	_tween.tween_callback(_drop_cover)


## The session is over in the middle of it.
func abandon() -> void:
	is_covering = false
	if _tween != null:
		_tween.kill()
	_drop_cover()
	_drop_sounds()


## The owner of a body: on as if nothing had happened.
@rpc("authority", "call_local", "reliable")
func _go_on() -> void:
	for player: Player in _players():
		if player.is_multiplayer_authority():
			player.rotation.y = _turned
			player.set_pitch(_pitch)
			player.velocity = _velocity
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

func _show_cover() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var world: SubViewport = _screen.get_node(^"SubViewport") as SubViewport
	_picture.texture = ImageTexture.create_from_image(world.get_texture().get_image())
	_picture.material = _screen.material
	_picture.size = _screen.size
	_cover.self_modulate = Color.WHITE
	_cover.visible = true
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_interval(PATIENCE)
	_tween.tween_property(_cover, "self_modulate", DARK, DISSOLVE)


func _drop_cover() -> void:
	_cover.visible = false
	_picture.texture = null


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
