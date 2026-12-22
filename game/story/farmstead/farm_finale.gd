class_name FarmFinale
extends Node
## The end of chapter 2 on the track behind the gate (docs/story/SCRIPT_2026-12-22.md, "The way out and the storm"), live:
## the weather turns, the engine dies some thirty metres on, the farmer runs after them and is torn apart by the cow; with
## the bolt that makes her stand up the engine catches. Whoever then only looks for nine seconds is dead.
##
## The host counts (`tick`, called by `FarmsteadStory`); every peer has the weather and the figures by the same clock.

## Host: she has them all. The story takes the team back to the checkpoint.
signal lost
## Host: the truck is at the end of the track.
signal driven_off

enum Stage { NONE, STORM, STALL, GO, RUSH, OVER }

const STORM_SECONDS: float = 7.0
const STALL_WITHIN: float = 3.0
## He gets this much nearer to them than the artist's mark (a share of the way to the truck): from their seats it is far.
const NEARER: float = 0.33
## From the last cough of the engine to the first step of the farmer.
const HE_COMES_AFTER: float = 1.0
## With the engine running and the wheels still: so long.
const PATIENCE: float = 9.0
const MOVING: float = 1.0
## The truck that comes back to her does not need to wait.
const TOO_NEAR: float = 5.0
const END_WITHIN: float = 9.0
const ALWAYS_COUGHS: int = 1000
const SCARE_SECONDS: float = FarmFinaleShow.RUSH_SECONDS + FarmFinaleShow.FACE_SECONDS

var stage: Stage = Stage.NONE
var storm: Storm
var show: FarmFinaleShow

var _level: Node3D
var _farm: Node3D
var _truck: Vehicle
var _hunters: FarmHunters
var _narrator: StoryNarrator
var _clock: float = 0.0
var _idle: float = 0.0
var _exit: Vector3
var _stall: Vector3
var _caught: Vector3
var _end: Vector3


static func create(level: Node3D, farm: Node3D, truck: Vehicle, hunters: FarmHunters, narrator: StoryNarrator) -> FarmFinale:
	var finale: FarmFinale = FarmFinale.new()
	finale.name = "Finale"
	finale._level = level
	finale._farm = farm
	finale._truck = truck
	finale._hunters = hunters
	finale._narrator = narrator
	finale._exit = SteppeKit.marker(farm, "trigger_farm_exit")
	finale._stall = SteppeKit.marker(farm, "marker_exit_stall")
	finale._caught = SteppeKit.marker(farm, "marker_farmer_caught").lerp(finale._stall, NEARER)
	finale._end = SteppeKit.marker(farm, "marker_exit_end")
	finale.storm = Storm.create(level)
	level.add_child(finale)
	return finale


func _ready() -> void:
	multiplayer.peer_connected.connect(_send_state)


## The truck is out of the farm: from here on nobody hunts but in this scene.
func is_on() -> bool:
	return stage != Stage.NONE


## Host, every tick of the way out. `all_aboard`: everybody alive sits in the truck.
func tick(delta: float, all_aboard: bool) -> void:
	_clock += delta
	match stage:
		Stage.NONE:
			if all_aboard and _truck.global_position.x > _exit.x:
				_go(Stage.STORM)
		Stage.STORM:
			if all_aboard and _is_past(_stall, STALL_WITHIN):
				_truck.choke()
				_truck.coughs_left = ALWAYS_COUGHS
				_hunters.rest_farmer()
				_narrator.player_line("F2_GRP_STALLED", _truck.global_position)
				_go(Stage.STALL)
		Stage.STALL:
			if _clock >= HE_COMES_AFTER + FarmFinaleShow.RUN_SECONDS + FarmFinaleShow.STRIKE:
				_truck.coughs_left = 0
				_truck.set_engine(Vehicle.EngineState.RUNNING)
				_narrator.message("F2_MSG_DRIVE")
				_idle = 0.0
				_go(Stage.GO)
		Stage.GO:
			_watch_them_go(delta, all_aboard)
		Stage.RUSH:
			if _clock >= SCARE_SECONDS:
				_go(Stage.OVER)
				lost.emit()


func _watch_them_go(delta: float, all_aboard: bool) -> void:
	_idle = 0.0 if all_aboard and absf(_truck.speed) > MOVING else _idle + delta
	if _idle >= PATIENCE or _flat(_truck.global_position, _caught) < TOO_NEAR:
		_go(Stage.RUSH)
	elif all_aboard and _is_past(_end, END_WITHIN):
		_go(Stage.OVER)
		driven_off.emit()


## Near the point or already on beyond it (seen from the gate).
func _is_past(point: Vector3, near: float) -> bool:
	return _flat(_truck.global_position, point) < near or _flat(_truck.global_position, _exit) > _flat(point, _exit) + near


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _go(next: Stage) -> void:
	_apply_stage.rpc(int(next), 0.0)


@rpc("authority", "call_local", "reliable")
func _apply_stage(next: int, since: float) -> void:
	stage = next as Stage
	_clock = since
	if stage != Stage.NONE:
		storm.begin(STORM_SECONDS)
	match stage:
		Stage.NONE:
			_clear()
		Stage.STALL:
			_begin_show(since - HE_COMES_AFTER - FarmFinaleShow.RUN_SECONDS)
		Stage.GO:
			if show == null:
				_begin_show(FarmFinaleShow.STRIKE + since)
		Stage.RUSH:
			if show != null:
				show.rush()


func _begin_show(since: float) -> void:
	if show != null:
		return
	show = FarmFinaleShow.play(_level, _caught, _exit, since)
	show.storm = storm
	show.farm = _farm
	show.truck = _truck


## Host: a checkpoint. The sky clears, she was never there.
func reset() -> void:
	if multiplayer.is_server():
		_go(Stage.NONE)


func _clear() -> void:
	storm.calm()
	if show != null:
		show.queue_free()
		show = null


func _send_state(to: int) -> void:
	if multiplayer.is_server() and stage != Stage.NONE:
		_apply_stage.rpc_id(to, int(stage), _clock)
