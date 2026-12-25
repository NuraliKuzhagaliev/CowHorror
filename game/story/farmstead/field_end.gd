class_name FieldEnd
extends RefCounted
## The farm's half of the ride through the field (`FieldRide`): her waves go on where the steppe's level left off, and end
## some 130 m before the fence. Then she gets behind the last of them, and the last stretch is `ArrivalChase`'s. Host only,
## ticked by `FarmsteadStory`.

## So far before the end of the track (metres) no new wave begins, and she is behind them.
const WAVES_TO: float = 165.0
const FOLLOWS_FROM: float = 140.0
## She gets there in so many seconds, or the chase goes on from where she is.
const FOLLOW_LIMIT: float = 5.0
## She stays over one she has caught for so long while the others ride on.
const OVER_THE_BODY: float = 9.0

var ride: FieldRide
var is_on: bool = false

var _chase: ArrivalChase
var _hunters: FarmHunters
var _follows: float = -1.0
var _over: float = 0.0


func _init(level: Node3D, hunters: FarmHunters, chase: ArrivalChase) -> void:
	_chase = chase
	_hunters = hunters
	ride = FieldRide.create(level, hunters.cow, hunters.stage, FieldRoute.of(level.get_node(^"SteppeField") as Node3D, level.get(&"farm") as Node3D))
	ride.caught.connect(_on_caught)
	is_on = level.multiplayer.is_server() and ride.take_up()


## A checkpoint was loaded: the field is behind them.
func stop() -> void:
	is_on = false
	ride.stop()


func tick(delta: float, team: Array[Player]) -> void:
	var living: Array[Player] = team.filter(func(player: Player) -> bool: return not player.is_dead)
	if living.is_empty() or SeamlessCut.is_crossing:
		return
	if ride.is_held:
		_over -= delta
		if _over <= 0.0:
			ride.resume()
		return
	var left: float = ride.route.length() - ride.spread(living).x
	ride.hunt.holds_back = left <= WAVES_TO
	ride.tick(delta, living)
	if _follows < 0.0:
		if left <= FOLLOWS_FROM and ride.hunt.is_quiet():
			_follows = 0.0
			ride.hunt.follow()
		return
	_follows += delta
	if _follows >= FOLLOW_LIMIT or ride.hunt.is_behind(ride.route.project(ride.cow.global_position), ride.riders_of(living, delta)):
		is_on = false
		ride.is_on = false
		_chase.take_over()


## As anywhere on the farm: that one is dead, the others go on; with the last of them the level begins again at the end of
## the field.
func _on_caught(player: Player) -> void:
	_over = OVER_THE_BODY
	if KillDirector.current != null:
		_hunters.cow.set_combat(true, false)
		_hunters.cow.catch_player(player)
	elif DeathDirector.current != null:
		DeathDirector.current.kill(player.get_multiplayer_authority())
