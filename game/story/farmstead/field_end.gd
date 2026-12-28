class_name FieldEnd
extends RefCounted
## The farm's half of the ride through the field (`FieldRide`): they think that she is gone. The lull goes on where the
## steppe's level left off, then the corn behind them bursts and she runs them to the fence, where the last stretch is
## `ArrivalChase`'s. Host only, ticked by `FarmsteadStory`.

## So far before the end of the track (metres) the first of them is at the fence, and she slows down behind them.
const HANDS_OVER: float = 45.0
## A checkpoint in the middle of the lull: whoever fell before rides on from here, and a death in the last run begins here
## again. From this metre on, and not before the change of the level is over.
const CHECKPOINT: String = "cp2_00"
const CHECKPOINT_FROM: float = 226.0
const RIDES_IN_AT: float = 238.0
const RIDES_APART: float = 2.2
const RIDES_AT: float = 3.5
## She stays over one she has caught for so long while the others ride on.
const OVER_THE_BODY: float = 9.0

## Host: the lines of the ride are said by whoever tells the farm's story.
var ride: FieldRide
var is_on: bool = false
## They are being put into the saddle.
var is_mounting: bool = false

var _level: Node3D
var _chase: ArrivalChase
var _hunters: FarmHunters
var _over: float = 0.0
var _is_saved: bool = false


func _init(level: Node3D, hunters: FarmHunters, chase: ArrivalChase) -> void:
	_level = level
	_chase = chase
	_hunters = hunters
	ride = FieldRide.create(level, hunters.cow, hunters.stage, FieldRoute.of(level.get_node(^"SteppeField") as Node3D, level.get(&"farm") as Node3D))
	ride.caught.connect(_on_caught)
	_chase.ride = ride
	is_on = level.multiplayer.is_server() and ride.take_up()


## A checkpoint was loaded: the field is behind them.
func stop() -> void:
	is_on = false
	is_mounting = false
	ride.stop()


func tick(delta: float, team: Array[Player]) -> void:
	var living: Array[Player] = team.filter(func(player: Player) -> bool: return not player.is_dead)
	if living.is_empty() or SeamlessCut.is_crossing or is_mounting:
		return
	if ride.is_held:
		_over -= delta
		if _over <= 0.0:
			ride.resume()
		return
	var ahead: Vector2 = ride.spread(living)
	_mind_the_checkpoint(ahead)
	ride.tick(delta, living)
	if ride.hunt.is_chase() and ride.route.length() - ahead.x <= HANDS_OVER:
		is_on = false
		ride.give_her_away()
		_chase.take_over()


## Host: the last act begins again: everybody in the saddle where the corn ends (a save from there).
func begin_again() -> void:
	is_on = true
	is_mounting = true
	_is_saved = true
	# The save puts everybody on their feet at its spawn point a moment from now.
	for frame: int in 4:
		await _level.get_tree().physics_frame
		if not is_instance_valid(_level) or not _level.is_inside_tree() or not is_mounting:
			return
	_mount(_team().filter(func(player: Player) -> bool: return not player.is_dead), RIDES_IN_AT)
	await _level.get_tree().physics_frame
	await _level.get_tree().physics_frame
	if is_instance_valid(_level) and _level.is_inside_tree() and is_mounting:
		is_mounting = false
		ride.begin_in_the_lull()


func _mind_the_checkpoint(ahead: Vector2) -> void:
	var service: CheckpointService = CheckpointService.current
	if _is_saved or service == null or service.is_quiet() or ahead.x < CHECKPOINT_FROM or not ride.hunt.is_quiet():
		return
	_is_saved = true
	var fallen: Array[Player] = _team().filter(func(player: Player) -> bool: return player.is_dead)
	service.reach(_level, CHECKPOINT, ride.ground(Vector2(RIDES_IN_AT, 0.0)) + Vector3.UP * 0.4, FarmsteadStory.LEVEL_INDEX)
	if fallen.is_empty():
		return
	await _level.get_tree().physics_frame
	await _level.get_tree().physics_frame
	if is_instance_valid(_level) and _level.is_inside_tree() and is_on:
		_mount(fallen.filter(func(player: Player) -> bool: return is_instance_valid(player) and not player.is_dead), ahead.y - RIDES_APART)


## Host: these sit on free bikes of the farm on the track, the first at this metre, the others behind, and roll.
func _mount(team: Array[Player], first: float) -> void:
	var free: Array[Vehicle] = []
	for index: int in 4:
		var bike: Vehicle = _level.get_node_or_null("Bike%d" % index) as Vehicle
		if bike != null and (bike.driver() == 0 or team.any(func(player: Player) -> bool: return bike.driver() == player.get_multiplayer_authority())):
			free.append(bike)
	for index: int in mini(team.size(), free.size()):
		var at: Vector2 = Vector2(first - RIDES_APART * index, 0.0)
		var way: Vector3 = ride.route.way_at(at.x)
		free[index].rotation.y = atan2(-way.x, -way.z)
		free[index].return_to(ride.ground(at) + Vector3.UP * 0.1)
		Arrivals.send(team[index], ride.ground(at) + Vector3.UP * 0.1)
		free[index].seat(team[index])
		free[index].roll(RIDES_AT)


func _team() -> Array[Player]:
	return Graybox.players(_level.get_tree())


## As anywhere on the farm: that one is dead, the others go on; with the last of them the last checkpoint is loaded.
func _on_caught(player: Player) -> void:
	_over = OVER_THE_BODY
	if KillDirector.current != null:
		_hunters.cow.set_combat(true, false)
		_hunters.cow.catch_player(player)
	elif DeathDirector.current != null:
		DeathDirector.current.kill(player.get_multiplayer_authority())
