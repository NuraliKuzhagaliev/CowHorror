class_name BotN1
extends RefCounted
## A bot that plays chapter 1 beat by beat through the level's own entry points (docs/chapters/n1_mechanics.md "bot"):
## it follows Arman, knocks at the outhouse, opens it, stays away from the tree, finds the jacket and the camcorder,
## lets the recording play, flees on a bike along the road and the ruts and walks into the farm zone.
## `tick` is a Callable(delta: float) the owner awaits: a test advances the clocks by hand, the integration bot
## (WP-I) lets real time pass. Everything the bot touches is public API of the level and of N1Story.

const STEP: float = 0.25
const RIDE_LIFT: Vector3 = Vector3(0.0, 0.5, 6.0)

var level: Node3D
var story: N1Story
var players: Array[Player]
var tick: Callable
## Beats reached, in order (the test reads it).
var beats: Array[String] = []
var elapsed: float = 0.0


func _init(level_node: Node3D, team: Array[Player], tick_callable: Callable) -> void:
	level = level_node
	story = level_node.get("story") as N1Story
	players = team
	tick = tick_callable


func _step(seconds: float = STEP) -> void:
	elapsed += seconds
	await tick.call(seconds)


## Steps until `phase` is reached (or passed); false after `limit` seconds.
func until(phase: N1Story.Phase, limit: float) -> bool:
	var spent: float = 0.0
	while story.phase < phase and spent < limit:
		await _step()
		spent += STEP
	return story.phase >= phase


func pass_seconds(seconds: float) -> void:
	var left: float = seconds
	while left > 0.0:
		await _step()
		left -= STEP


func _put_all(at: Vector3) -> void:
	for index: int in players.size():
		players[index].global_position = at + Vector3(float(index), 0.0, 0.0)


## The ride: everybody pedals behind Arman until he reaches the station.
func ride_behind_arman() -> void:
	var arman: ScriptedMover = level.get_node("Arman") as ScriptedMover
	var spent: float = 0.0
	while story.phase == N1Story.Phase.RIDE and spent < 400.0:
		_put_all(arman.global_position + RIDE_LIFT)
		await _step()
		spent += STEP
	beats.append("ride")


## At the station: wait for Arman to go in, knock, wait out his 20 s, open the door (the crow), check.
func station_and_toilet() -> void:
	var outhouse: N1Outhouse = level.get("story").get("_outhouse") as N1Outhouse
	_put_all(N1Rules.CHECKPOINT_SPAWN)
	await until(N1Story.Phase.TOILET, 60.0)
	beats.append("station")
	outhouse.use_door(players[0])
	await until(N1Story.Phase.SCARED, 40.0)
	beats.append("toilet")
	await pass_seconds(3.0)
	_put_all(N1Rules.OUTHOUSE_FRONT + Vector3(-1.5, 0.5, 0.0))
	outhouse.use_door(players[0])
	await until(N1Story.Phase.TREE, 20.0)
	beats.append("check")
	_put_all(N1Rules.CHECKPOINT_SPAWN)


## The tree: the players keep away from it (more than 15 m) and Arman is taken.
func wait_for_the_scream() -> bool:
	var found: bool = await until(N1Story.Phase.FIND, 200.0)
	beats.append("scream")
	return found


## The find: the jacket, then the camcorder, then the recording (no scene in a test: it is skipped at once).
func find_the_camera() -> void:
	var jacket: StoryProp = level.get_node("PropJacket") as StoryProp
	var camera: WorldItem = level.get_node("Camcorder") as WorldItem
	_put_all(N1Story.JACKET_SPOT + Vector3(1.0, 0.5, 0.0))
	jacket._on_interacted(players[0])
	await pass_seconds(1.0)
	players[0].inventory.pick_up(camera)
	await until(N1Story.Phase.TAPE, 5.0)
	beats.append("camera")
	await until(N1Story.Phase.COW, N1Rules.TAPE_AUTOPLAY + 5.0)
	beats.append("recording")


## The path of the escape: from the rack along the road to the barrier, then the ruts to the farm edge.
static func escape_path() -> PackedVector3Array:
	var path: PackedVector3Array = PackedVector3Array([N1Rules.CHECKPOINT_SPAWN, Vector3(30.0, 0.0, -1000.0), Vector3(30.0, 0.0, -1280.0)])
	path.append_array(N1Rules.CORN_TRACK)
	path.append(Vector3(395.0, 0.0, -1595.0))
	return path


## Rides `path` on a real bike at the speed the surface allows (road `road_speed`, ruts `rut_speed`). Returns false if
## the rider died on the way. The bike is only moved; its occupant list makes the cow count him as a rider.
func ride(path: PackedVector3Array, road_speed: float, rut_speed: float, rider: Player) -> bool:
	var bike: Vehicle = level.get_node("Bike0") as Vehicle
	bike.occupants = [rider.get_multiplayer_authority()]
	var chase: N1Chase = story.chase
	var peer: int = rider.get_multiplayer_authority()
	var travelled: float = 0.0
	var length: float = PathWalker.length(path)
	while travelled < length and not rider.is_dead and story.phase < N1Story.Phase.DONE:
		var at: Vector3 = PathWalker.point_at(path, travelled)
		var speed: float = rut_speed if N1Rules.in_corn(at) else road_speed
		chase.speed_override[peer] = speed
		rider.global_position = at + Vector3(0.0, 0.5, 0.0)
		bike.global_position = at
		travelled += speed * STEP
		await _step()
	chase.speed_override.erase(peer)
	bike.occupants = []
	return not rider.is_dead
