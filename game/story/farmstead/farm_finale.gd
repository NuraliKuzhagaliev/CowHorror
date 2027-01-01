class_name FarmFinale
extends Node
## The end of chapter 2 on the track behind the gate (docs/story/SCRIPT_2026-12-22.md, "The way out and the storm"), live:
## the weather turns, the engine dies some thirty metres on, the farmer runs after them, counts them and is taken by the
## cow; when she has picked up his lantern the engine catches, and the lantern follows them. Whoever then only looks for
## nine seconds is dead.
##
## The host counts (`tick`, called by `FarmsteadStory`); every peer has the weather and the figures by the same clock.

## Host: she has them all. The story takes the team back to the checkpoint.
signal lost
## Host: the truck is at the end of the track.
signal driven_off
## Host: somebody in the truck says this now (`FarmTalks`).
signal wants_said(beats: Array)

enum Stage { NONE, STORM, STALL, GO, RUSH, OVER }

const STORM_SECONDS: float = 7.0
const STALL_WITHIN: float = 3.0
## He gets this much nearer to them than the artist's mark (a share of the way to the truck): from their seats it is far.
const NEARER: float = 0.55
## And so much to the side: from the front seats he is in the rear window, not behind the post of the door.
const ASIDE: float = 0.9
## From the last cough of the engine to the first step of the farmer.
const HE_COMES_AFTER: float = 1.0
## Everybody looks back at him: when he sets out, for a moment; and from his first finger until she has the lantern. The
## engine is dead and nobody can be hurt in this time. [this stage's clock, seconds, degrees of view]; the last one goes on
## where the one before it ends (`LookLock.LONGEST`).
const EYES: Array[Vector3] = [
	Vector3(1.6, 2.6, 0.0),
	Vector3(HE_COMES_AFTER + FarmFinaleShow.RUN_SECONDS + FarmFinaleShow.COUNTS_FROM - 0.4, 9.9, 46.0),
	Vector3(HE_COMES_AFTER + FarmFinaleShow.RUN_SECONDS + FarmFinaleShow.STRIKE + 0.1, FarmFinaleShow.ENGINE_AFTER + 0.1, 46.0),
]
## Whoever sits in the cab turns round and leans to its middle, to see through the rear window: so near it the eyes come
## (the truck's own space; only along and across), and so fast (a share a second).
const LEANS_TO: Array[Vector2] = [Vector2(-0.04, 0.5), Vector2(0.04, 0.5), Vector2(-0.2, 0.95), Vector2(0.2, 0.95)]
const LEANS_IN: float = 1.6
const EYES_ABOVE: float = 1.9
## While he points past them at the bed: so far under his feet they look, and so long after she has him they are on him again.
const EYES_SINK: float = 0.9
const BACK_ON_HIM: float = 0.1
## Whoever sits in the bed itself has her an arm's length away: their eyes go so far of the way from him to her face, and do not narrow. By the tail
## gate he is behind them and she is before them: there they see her alone.
const TO_HER: float = 0.7
## [this stage's clock (STALL, then GO), the talk].
const COUNTED_AT: float = HE_COMES_AFTER + FarmFinaleShow.RUN_SECONDS + FarmFinaleShow.COUNTS_FROM + 0.5
const LIGHT_SEEN_AT: float = 2.4
const NOT_HIM_AT: float = 6.6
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
var _eyes: LookLock
## This peer: how far the own player leans to the rear window (0 to 1).
var _leant: float = 0.0
## Host: what of this stage has been done (index of `EYES`, talks).
var _done: Dictionary[StringName, bool] = {}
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
	finale._caught += (finale._stall - finale._caught).cross(Vector3.UP).normalized() * ASIDE
	finale._end = SteppeKit.marker(farm, "marker_exit_end")
	finale.storm = Storm.create(level)
	# Her limbs are sewn while the level is loading, not in the frame in which the farmer runs out after the truck.
	for length: float in [CowFarmerBeats.LEG_LENGTH, CowFarmerBeats.ARM_LENGTH]:
		FleshTentacle.prepare(length)
	finale._eyes = LookLock.create(finale)
	level.add_child(finale)
	return finale


func _ready() -> void:
	multiplayer.peer_connected.connect(_send_state)


func _process(delta: float) -> void:
	var leans: bool = stage == Stage.STALL and _eyes.is_on()
	if not leans and _leant <= 0.0:
		return
	_leant = move_toward(_leant, 1.0 if leans else 0.0, delta * LEANS_IN)
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority():
			player.eyes_leant = _lean_of(player) * smoothstep(0.0, 1.0, _leant)


## The level goes with somebody still leaning: the player stays, with their eyes in their own head.
func _exit_tree() -> void:
	for player: Player in Graybox.players(get_tree()):
		if _leant > 0.0 and player.is_multiplayer_authority():
			player.eyes_leant = Vector3.ZERO


## From where the eyes of this rider are to the rear window (world space); nothing for whoever sits in the open bed.
func _lean_of(player: Player) -> Vector3:
	if player.vehicle != _truck or player.seat < 0 or player.seat >= LEANS_TO.size():
		return Vector3.ZERO
	var seat: Vector3 = _truck.seat_offsets[player.seat]
	return _truck.global_basis * Vector3(LEANS_TO[player.seat].x - seat.x, 0.0, LEANS_TO[player.seat].y - seat.z)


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
			_look_back()
			_look_past_them()
			if _clock >= COUNTED_AT:
				_say_once(&"counts", FarmTalks.COUNTS)
			if _clock >= HE_COMES_AFTER + FarmFinaleShow.RUN_SECONDS + FarmFinaleShow.STRIKE + FarmFinaleShow.ENGINE_AFTER:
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


## Host: whatever they look at, their eyes go back to him.
func _look_back() -> void:
	for index: int in EYES.size():
		var called: StringName = StringName("eyes_%d" % index)
		if _clock >= EYES[index].x and _clock < EYES[index].x + EYES[index].y and not _done.has(called):
			_done[called] = true
			_eyes.hold_on(_caught + Vector3.UP * EYES_ABOVE, EYES[index].x + EYES[index].y - _clock, EYES[index].z)


## Once more past them (`BedGuest`): the eyes sink for a moment, so that both he and what he points at are to be seen; then they are on him again.
func _look_past_them() -> void:
	if show == null or BedGuest.of(_truck) == null:
		return
	var comes_at: float = HE_COMES_AFTER + FarmFinaleShow.RUN_SECONDS + show.counted_until() + BedGuest.STIRS_AFTER
	var back_at: float = HE_COMES_AFTER + FarmFinaleShow.RUN_SECONDS + BACK_ON_HIM
	if _clock >= comes_at and _clock < back_at and not _done.has(&"eyes_past"):
		_done[&"eyes_past"] = true
		var point: Vector3 = _caught + Vector3.DOWN * EYES_SINK
		_eyes.hold_on(point, back_at - _clock + 0.2, EYES[1].z)
		for player: Player in Graybox.players(get_tree()):
			var seat: int = _truck.occupants.find(player.get_multiplayer_authority())
			if TruckLayout.is_bed(seat):
				var her: Vector3 = BedGuest.of(_truck).face_for(seat)
				if not BedGuest.is_by_the_tail(seat):
					her = _between(player.view_transform().origin, point, her)
				_eyes.hold_those([player], her, back_at - _clock + 0.2)
	elif _clock >= back_at and _done.has(&"eyes_past") and not _done.has(&"eyes_again"):
		_done[&"eyes_again"] = true
		_eyes.hold_on(_caught + Vector3.UP * EYES_ABOVE, maxf(EYES[1].x + EYES[1].y - _clock, 0.1), EYES[1].z)


## A point `TO_HER` of the turn from him to her, as these eyes see the two.
static func _between(eyes: Vector3, him: Vector3, her: Vector3) -> Vector3:
	return eyes + eyes.direction_to(him).slerp(eyes.direction_to(her), TO_HER) * 4.0


func _say_once(called: StringName, beats: Array) -> void:
	if not _done.has(called):
		_done[called] = true
		wants_said.emit(beats)


func _watch_them_go(delta: float, all_aboard: bool) -> void:
	if absf(_truck.speed) > MOVING:
		if _clock >= LIGHT_SEEN_AT:
			_say_once(&"lantern", FarmTalks.LANTERN)
		if _clock >= NOT_HIM_AT:
			_say_once(&"not_him", FarmTalks.NOT_HIM)
	_idle = 0.0 if all_aboard and absf(_truck.speed) > MOVING else _idle + delta
	if _idle >= PATIENCE or _flat(_truck.global_position, show.her_place() if show != null else _caught) < TOO_NEAR:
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
	if stage != Stage.GO:
		_done.clear()
	if stage != Stage.NONE:
		storm.begin(STORM_SECONDS)
	match stage:
		Stage.NONE:
			_clear()
		Stage.STALL:
			_begin_show(since - HE_COMES_AFTER - FarmFinaleShow.RUN_SECONDS)
		Stage.GO:
			if show == null:
				_begin_show(FarmFinaleShow.STRIKE + FarmFinaleShow.ENGINE_AFTER + since)
			show.follow(since)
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
