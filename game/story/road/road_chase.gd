class_name RoadChase
extends Node
## The end of chapter 1: the cow under the last lamp, the chase down the old road, her block ahead that turns the
## team onto the dirt track, the corn where the bikes are gently led, and the dark at the end. The host runs it.
## Being caught by her takes everybody back to the tree to run it again.

signal ended

enum Stage { IDLE, SEEN, FOLLOW, BLOCK, OFF_ROAD, CORN, ENDED, CAUGHT }

## Model coordinates.
const FIRST_SEEN: Vector3 = Vector3(1691.2, 0.1, 76.8)
const WAIT_SPOT: Vector3 = Vector3(1745.6, 0.1, 82.3)
const BLOCK_SPOT: Vector3 = Vector3(1913.2, 0.1, 58.5)
const GUIDES: PackedVector3Array = [
	Vector3(1891.5, 0.1, 102.1), Vector3(1896.9, 0.2, 111.4), Vector3(1902.0, 0.2, 120.8), Vector3(1906.5, 0.1, 130.3),
	Vector3(1910.4, 0.0, 140.0), Vector3(1913.4, 0.3, 149.9), Vector3(1915.5, 0.2, 160.0), Vector3(1917.0, 0.1, 170.3),
]
## The team riding past this starts the chase; nearing the turn brings her out ahead; past these they are off the
## road, in the corn, rid of her, at the end.
const CHASE_X: float = 1755.9
const BLOCK_X: float = 1835.0
const OFF_ROAD_Z: float = 88.0
const CORN_Z: float = 104.0
const LOST_Z: float = 114.0
const END_Z: float = 150.0
## She comes by herself if nobody moves for this long.
const PATIENCE: float = 25.0
const CATCH_REACH: float = 1.9
const CRUMB: float = 1.5
## Her speed against the bike's top: far behind, in the middle, close. Ahead of a runner even when close.
const FAR_GAP: float = 35.0
const NEAR_GAP: float = 14.0
const SPEEDS: Vector3 = Vector3(1.25, 1.0, 0.9)
const WALK: float = 1.6
## Having lost them in the corn she prowls at its edge; whoever comes this near again is hunted again.
const NOTICE: float = 15.0
const EDGE: Vector3 = Vector3(1890.0, 0.1, 97.0)
const MOO_EVERY: float = 9.0
const BLOCK_PATIENCE: float = 10.0
## Hardly moving for this long while driving: she is stuck and is put on the next point of the way.
const STUCK_SECONDS: float = 1.5
const STUCK_MOVE: float = 0.4
## The black card after the kill scene, until it starts again.
const CAUGHT_SECONDS: float = 4.0
## A kill scene that never reports back is given up on after this long.
const SCENE_LIMIT: float = 45.0
const BELL_EVERY: float = 3.5
## Her voices (generated sets, AiSfx): the plain moo of the first sight, the bellow that starts the chase, the growl.
const COW_MOO: String = "ai:cow_moo"
const COW_ALERT: String = "ai:cow_alert"
const COW_GROWL: String = "ai:cow_growl"
## How fast a bike in the corn is turned towards the way out (radians per second).
const LEAD_RATE: float = 0.55

var stage: Stage = Stage.IDLE
var stage_time: float = 0.0
var cow: N1Zorka

var _level: Node3D
var _narrator: StoryNarrator
var _trails: Dictionary[int, PackedVector3Array] = {}
var _lamp: SpotLight3D
var _bell_clock: float = 0.0
var _bells: int = 0
## Host: she has lost the team and waits at the edge of the field.
var _lost: bool = false
var _moo_clock: float = 0.0
var _stuck_clock: float = 0.0
var _stuck_from: Vector3 = Vector3.ZERO
## Seconds of stage time when the card went up (INF while the kill scene plays).
var _card_at: float = INF
## On every peer: the local rider is led through the corn.
var _leading: bool = false


static func create(level: Node3D, narrator: StoryNarrator) -> RoadChase:
	var made: RoadChase = RoadChase.new()
	made.name = "Chase"
	made._level = level
	made._narrator = narrator
	made.cow = N1Zorka.new()
	made.cow.name = "Cow"
	made.cow.position = RiversideKit.to_world(FIRST_SEEN) + Vector3.UP * 0.3
	made.cow.visible = false
	made.cow.collision_layer = 0
	level.add_child(made.cow)
	# The debug builds' state label has no place in the story.
	for label: Node in made.cow.find_children("*", "Label3D", true, false):
		(label as Label3D).visible = false
	level.add_child(made)
	return made


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer)
	# The last working lamp of the road, over where she stands.
	_lamp = SpotLight3D.new()
	_lamp.name = "CowLamp"
	_lamp.spot_range = 12.0
	_lamp.spot_angle = 40.0
	_lamp.light_color = Color("d9893a")
	_lamp.light_energy = 6.0
	_lamp.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_lamp.visible = false
	add_child(_lamp)


static func to_model(world: Vector3) -> Vector3:
	return Transform3D(Basis(Vector3.UP, RiversideKit.TURN), RiversideKit.OFFSET).affine_inverse() * world


## Host: somebody looks back and there she is.
func begin() -> void:
	if not multiplayer.is_server():
		return
	# She walks through parked and ridden bikes alike: a bicycle never holds a cow up.
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		cow.add_collision_exception_with(node as PhysicsBody3D)
	_trails.clear()
	_lost = false
	cow.set_combat(false, false)
	_stand(FIRST_SEEN, FIRST_SEEN.direction_to(WAIT_SPOT))
	_apply_scene.rpc(true, true, false)
	_enter(Stage.SEEN)
	_narrator.cue(StoryNarrator.BELL, cow.global_position + Vector3.UP, 4.0, 1.0, 120.0)
	# Still only a cow standing on the road: a plain, low moo (the monster is heard later).
	_narrator.cue(COW_MOO, cow.global_position + Vector3.UP, 4.0, 1.0, 150.0)
	_narrator.player_line("FR_COW", cow.global_position)


func _enter(next: Stage) -> void:
	stage = next
	stage_time = 0.0


func _stand(at: Vector3, facing: Vector3) -> void:
	var way: Vector3 = (Basis(Vector3.UP, RiversideKit.TURN) * facing) * Vector3(1.0, 0.0, 1.0)
	cow.place(RiversideKit.to_world(at) + Vector3.UP * 0.2, atan2(-way.x, -way.z))


func _physics_process(delta: float) -> void:
	# The lamp is where she stands, on every peer.
	_lamp.global_position = cow.global_position + Vector3.UP * 7.0
	if _leading:
		_lead(delta)
	if not multiplayer.is_server() or stage == Stage.IDLE or stage == Stage.ENDED:
		return
	stage_time += delta
	if stage == Stage.CAUGHT:
		if _card_at == INF and stage_time >= SCENE_LIMIT:
			_start_over(0, "")
		elif stage_time >= _card_at + CAUGHT_SECONDS:
			begin()
		return
	var team: Array[Player] = Graybox.players(get_tree())
	if team.is_empty():
		return
	_drop_crumbs(team)
	var spots: Array[Vector3] = []
	for player: Player in team:
		spots.append(to_model(player.global_position))
	match stage:
		Stage.SEEN:
			if spots.any(func(at: Vector3) -> bool: return at.x > CHASE_X) or stage_time >= PATIENCE:
				_narrator.player_line("FR_RUN", team[0].global_position)
				_narrator.cue(COW_ALERT, cow.global_position + Vector3.UP, 6.0, 1.0, 150.0)
				_enter(Stage.FOLLOW)
		Stage.FOLLOW:
			_follow(team)
			if spots.any(func(at: Vector3) -> bool: return at.x > BLOCK_X and at.z < OFF_ROAD_Z):
				_stand(BLOCK_SPOT, Vector3.LEFT)
				_narrator.cue(StoryNarrator.MOO, cow.global_position + Vector3.UP, 6.0, 1.0, 150.0)
				_narrator.player_line("FR_AHEAD", cow.global_position)
				_apply_scene.rpc(true, true, false)
				_enter(Stage.BLOCK)
		Stage.BLOCK:
			if spots.any(func(at: Vector3) -> bool: return at.x > BLOCK_X and at.z >= OFF_ROAD_Z):
				_apply_scene.rpc(true, false, false)
				_enter(Stage.OFF_ROAD)
			elif stage_time >= BLOCK_PATIENCE:
				# Nobody takes the turn: she does not stand there for ever.
				_follow(team)
		Stage.OFF_ROAD:
			_follow(team)
			if spots.any(func(at: Vector3) -> bool: return at.x > BLOCK_X and at.z > CORN_Z):
				_apply_scene.rpc(true, false, true)
				_enter(Stage.CORN)
		Stage.CORN:
			_corn(team, spots, delta)
	if cow.visible and stage != Stage.CAUGHT:
		_catch(team)


## Where each player went: she comes after them along it, never straight through what is in between.
func _drop_crumbs(team: Array[Player]) -> void:
	for player: Player in team:
		var peer: int = player.get_multiplayer_authority()
		if not _trails.has(peer):
			_trails[peer] = PackedVector3Array([RiversideKit.to_world(FIRST_SEEN), RiversideKit.to_world(WAIT_SPOT)])
		var trail: PackedVector3Array = _trails[peer]
		if trail[-1].distance_to(player.global_position) >= CRUMB:
			trail.append(player.global_position)
			_trails[peer] = trail


func _follow(team: Array[Player]) -> void:
	var prey: Player = team[0]
	for player: Player in team:
		if player.global_position.distance_to(cow.global_position) < prey.global_position.distance_to(cow.global_position):
			prey = player
	var trail: PackedVector3Array = _trails[prey.get_multiplayer_authority()]
	var nearest: int = 0
	for index: int in trail.size():
		if trail[index].distance_to(cow.global_position) < trail[nearest].distance_to(cow.global_position):
			nearest = index
	var goal: Vector3 = trail[nearest + 2] if nearest + 2 < trail.size() else prey.global_position
	cow.drive_to(goal, speed_for(prey.global_position.distance_to(cow.global_position), _bike_top()))
	_unstick(goal)


## A fence post or a corner never holds her for good.
func _unstick(goal: Vector3) -> void:
	_stuck_clock += get_physics_process_delta_time()
	if _stuck_clock < STUCK_SECONDS:
		return
	_stuck_clock = 0.0
	if cow.global_position.distance_to(_stuck_from) < STUCK_MOVE and cow.global_position.distance_to(goal) > 1.0:
		var way: Vector3 = goal - cow.global_position
		cow.place(goal + Vector3.UP * 0.2, atan2(-way.x, -way.z))
	_stuck_from = cow.global_position


static func speed_for(gap: float, bike_top: float) -> float:
	if gap > FAR_GAP:
		return bike_top * SPEEDS.x
	return bike_top * (SPEEDS.y if gap > NEAR_GAP else SPEEDS.z)


func _bike_top() -> float:
	return (_level.get_node(^"Bike0") as Vehicle).max_speed


func _corn(team: Array[Player], spots: Array[Vector3], delta: float) -> void:
	var near: bool = team.any(
		func(player: Player) -> bool: return player.global_position.distance_to(cow.global_position) < NOTICE)
	if not _lost and spots.all(func(at: Vector3) -> bool: return at.z > LOST_Z) and not near:
		_lost = true
	elif _lost and near:
		_lost = false
		_narrator.cue(COW_GROWL, cow.global_position + Vector3.UP, 4.0, 1.0, 100.0)
	if _lost:
		_prowl(delta)
	else:
		_follow(team)
	_bell_clock += delta
	if _bell_clock >= BELL_EVERY:
		_bell_clock = 0.0
		_bells += 1
		var side: float = 1.0 if _bells % 2 == 0 else -1.0
		_narrator.cue(StoryNarrator.BELL, team[0].global_position + team[0].global_basis.x * side * 9.0, -2.0, 1.0, 40.0)
	if spots.any(func(at: Vector3) -> bool: return at.z > END_Z):
		cow.go_away()
		_apply_scene.rpc(false, false, false)
		_narrator.cue(StoryNarrator.BREATH, team[0].global_position, 0.0, 1.0, 40.0)
		_level.card.rpc("MSG_CHAPTER_END", true)
		_enter(Stage.ENDED)
		ended.emit()


## She has somebody: the kill scene plays with him (docs/KILL_SCENE.md), and then the team starts again by the tree.
## She walks to the edge of the field and stands there listening, lowing now and then: the way back is hers.
func _prowl(delta: float) -> void:
	var edge: Vector3 = RiversideKit.to_world(EDGE)
	if Vector2(cow.global_position.x - edge.x, cow.global_position.z - edge.z).length() > 1.0:
		cow.drive_to(edge, WALK)
		_unstick(edge)
	else:
		cow.hold()
	_moo_clock += delta
	if _moo_clock >= MOO_EVERY:
		_moo_clock = 0.0
		_narrator.cue(StoryNarrator.MOO, cow.global_position + Vector3.UP, 2.0, 1.0, 90.0)


func _catch(team: Array[Player]) -> void:
	for player: Player in team:
		var apart: Vector3 = player.global_position - cow.global_position
		if Vector2(apart.x, apart.z).length() >= CATCH_REACH or absf(apart.y) >= 2.0:
			continue
		_enter(Stage.CAUGHT)
		_card_at = INF
		cow.hold()
		var director: KillDirector = KillDirector.current
		if director != null:
			cow.set_meta(KillDirector.HANDLER, _start_over)
			cow.set_combat(true, false)
			# Her own catch: she holds him, and the director plays the scene on every peer.
			if cow.combat:
				cow.catch_player(player)
		if director == null or not director.is_running_for(player.get_multiplayer_authority()):
			# No kill scenes in this session (a level on its own, in a tool): the card alone.
			_narrator.cue(COW_GROWL, cow.global_position + Vector3.UP, 8.0, 1.0, 80.0)
			_start_over(0, "")
		return


## Host: the card goes up, and behind it the fallen get up and everybody is put back by the tree.
func _start_over(victim_peer: int, kill_id: String) -> void:
	if stage != Stage.CAUGHT or _card_at != INF:
		return
	_card_at = stage_time
	var deaths: DeathDirector = DeathDirector.current
	if deaths != null and victim_peer != 0:
		deaths.fall(victim_peer)
	_level.card.rpc("MSG_CAUGHT", false)
	await get_tree().create_timer(1.4).timeout
	if not is_inside_tree():
		return
	cow.go_away()
	_apply_scene.rpc(false, false, false)
	_clear_remains.rpc(kill_id)
	if deaths != null:
		deaths.revive_all(RiversideKit.to_world(WAIT_SPOT) + Vector3.UP * 0.3)
	_level.back_to(WAIT_SPOT)


## Every peer: the run is taken back, so what the kill left lying goes too.
@rpc("authority", "call_local", "reliable")
func _clear_remains(kill_id: String) -> void:
	if kill_id == "":
		return
	var store: KillRemains = KillRemains.ensure_in(_level)
	store.discard(kill_id + "_arm")
	store.discard(kill_id + "_body")


## On every peer: true while the team is being led through the corn (the ambience plays the stalks around the rider).
func is_leading() -> bool:
	return _leading


## Every peer: whether she is there, her lamp, and whether the local rider is led.
@rpc("authority", "call_local", "reliable")
func _apply_scene(cow_shown: bool, lamp_on: bool, leading: bool) -> void:
	cow.visible = cow_shown
	cow.collision_layer = 1 << 3 if cow_shown else 0
	_lamp.visible = lamp_on
	_leading = leading


func _on_peer(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_scene.rpc_id(peer_id, cow.visible, _lamp.visible, _leading)


## In the corn a bike is turned, gently, towards the next point of the way.
func _lead(delta: float) -> void:
	var ride: Vehicle = Vehicle.of_peer(multiplayer.get_unique_id(), get_tree())
	if ride == null or ride.driver() != multiplayer.get_unique_id():
		return
	var here: Vector3 = to_model(ride.global_position)
	var next: Vector3 = GUIDES[-1]
	for point: Vector3 in GUIDES:
		if point.z > here.z + 4.0:
			next = point
			break
	var way: Vector3 = RiversideKit.to_world(next) - ride.global_position
	ride.rotation.y = rotate_toward(ride.rotation.y, atan2(-way.x, -way.z), LEAD_RATE * delta)
