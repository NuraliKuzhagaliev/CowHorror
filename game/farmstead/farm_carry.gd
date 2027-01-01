class_name FarmCarry
extends Node
## The farmer takes somebody (docs/story/SCRIPT_2026-12-22.md, "Catch 1 and 2"): he screams in their
## face (`FaceScream` tears the picture and the sound), then lifts them onto his shoulder or knocks them down and drags them by
## a leg, runs with them to a cage of the barn, puts them in and bolts it himself. Nothing goes dark: whoever is carried looks
## back over the yard, everybody else sees and hears where he goes. The last time he kills them with his hand
## (`FarmChoke`). The host decides the steps, every peer moves the two by the same clock.

## Host: he is done with this player (in the cage, or dead).
signal finished(peer: int)
## Host: a bottle at his feet has made him let this one go.
signal slipped(peer: int, at: Vector3)

enum Phase { NONE, SCREAM, GRAB, RUN, PUT, SHUT, CHOKE, STARTLED }

## They are turned round to him and have to look at him for so long.
const SCREAM_SECONDS: float = 0.9
const FACED_AFTER: float = 0.22
const GRAB_SECONDS: float = 1.15
## He first bends and takes hold, then lifts.
const LIFT_AFTER: float = 0.35
const PUT_SECONDS: float = 1.1
const SHUT_SECONDS: float = 0.9
## Where he stands to put somebody in: before the door, from its hinge (the cages lie north of their doors).
const BEFORE_DOOR: Vector3 = Vector3(0.5, 0.1, 1.15)
const CLOSE_ENOUGH: float = 0.45
## Something is in his way for so long: they are in the cage all the same.
const RUN_LIMIT: float = 30.0
## Dragged off to die, one still sees the hole go by for so long.
const LAST_DRAG: float = 2.2
## Something thrown that is heard at least so far and bursts so near to him makes him let go, before he is at the cage.
const STARTLES_LOUD: float = 8.0
const STARTLES_WITHIN: float = 3.0
const STARTLED_IN: Array[Phase] = [Phase.SCREAM, Phase.GRAB, Phase.RUN]
## He stops dead for so long; meanwhile they slide off him (from, to). Then he has no eyes for them for so long.
const STARTLED_SECONDS: float = 0.75
const SLIDES: Vector2 = Vector2(0.12, 0.6)
const SPARED_SECONDS: float = 8.0
## So often he drags somebody by a leg instead of taking them on his shoulder (above the ground too).
const BY_LEG: float = 0.5

var phase: Phase = Phase.NONE
var peer: int = 0
var cage: int = 0
var seat: CarrySeat
## While he kills with his hand.
var choke: FarmChoke

## Where it burst at his feet.
var burst: Vector3 = Vector3.INF

var _clock: float = 0.0
## How high they were when he let go.
var _slid_from: float = 0.0
var _farmer: FarmsteadFarmer
var _cages: FarmCages
## Host: the story takes them all (`StoryCapture`): not counted, never the last time.
var is_story: bool = false
## Host: the last time, in a hole where he cannot stand up: he drags them off into the dark and that is their end.
var _dies: bool = false
## Host: by a leg or on the shoulder is drawn here; a test may set `by_leg_chance`.
var by_leg_chance: float = BY_LEG
## How they stood when he got them.
var _found: Basis = Basis.IDENTITY


static func create(level: Node3D, farmer: FarmsteadFarmer, cages: FarmCages) -> FarmCarry:
	var carry: FarmCarry = FarmCarry.new()
	carry.name = "Carry"
	carry._farmer = farmer
	carry._cages = cages
	carry.seat = CarrySeat.new()
	carry.seat.name = "Seat"
	carry.seat.giant = farmer
	carry.add_child(carry.seat)
	level.add_child(carry)
	farmer.carry = carry
	return carry


func _ready() -> void:
	# Before the players, so that a body follows him in the same tick.
	process_physics_priority = -5
	multiplayer.peer_disconnected.connect(_on_peer_left)
	multiplayer.peer_connected.connect(_send_state)


## Every peer: the level goes (a checkpoint, the next chapter) while he has somebody. The player stays, the seat does not.
func _exit_tree() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player.carrier == seat and player.is_inside_tree():
			player.put_down(player.global_position, player.rotation.y)


func is_on() -> bool:
	return phase != Phase.NONE


func is_choking() -> bool:
	return phase == Phase.CHOKE and is_instance_valid(choke)


func holds(who: int) -> bool:
	return is_on() and peer == who


## Host: he has this player now. The last time he does not bring them to a cage any more.
func take(player: Player) -> void:
	var who: int = player.get_multiplayer_authority()
	var last: bool = not is_story and _cages.count_catch(who)
	var drags: bool = _farmer.is_crawling() or _farmer.is_crawled_to(player.global_position)
	_dies = last and drags
	last = last and not drags
	drags = drags or (not last and randf() < by_leg_chance)
	player.inventory.drop_all()
	var ride: Vehicle = Vehicle.of_peer(who, get_tree())
	if ride != null:
		ride.release_rider(who)
	var push: BikePush = BikePush.of_peer(who, get_tree())
	if push != null:
		push.release()
	# The host decides whether he has to turn them: on another peer he may stand a little elsewhere.
	var turns: bool = last and FarmChoke.needs_turn(player.global_transform, _farmer.global_position)
	_apply_taken.rpc(who, 0 if last else _cages.emptiest(), last, turns, player.global_transform, drags)


@rpc("authority", "call_local", "reliable")
func _apply_taken(who: int, into: int, last: bool, turns: bool, at: Transform3D, drags: bool = false) -> void:
	peer = who
	cage = into
	seat.ground = at
	_found = at.basis
	seat.up = 0.0
	seat.pose = CarrySeat.Pose.HELD_UP if last else (CarrySeat.Pose.DRAG if drags else CarrySeat.Pose.SHOULDER)
	_set_phase(Phase.CHOKE if last else Phase.SCREAM)
	var player: Player = captive()
	if player == null:
		return
	_hold(player, turns, 0.0)
	if not last:
		_farmer.throat.scream()
	Sfx.play_at(self, "hurt", at.origin + Vector3.UP, 2.0, 0.9, 30.0)
	if player.is_multiplayer_authority():
		player.shake(0.9)
		if not last:
			FaceScream.begin(self, SCREAM_SECONDS)


## Every peer: the player is in his hands; the last time the scene of it begins, so many seconds in.
func _hold(player: Player, turns: bool, since: float) -> void:
	if phase == Phase.CHOKE:
		seat.held = seat.ground
	player.be_carried(seat)
	if phase == Phase.CHOKE:
		choke = FarmChoke.begin(get_parent(), player, _farmer, seat, seat.ground, turns, since)


func _set_phase(next: Phase) -> void:
	phase = next
	_clock = 0.0


func captive() -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.get_multiplayer_authority() == peer:
			return node as Player
	return null


func _physics_process(delta: float) -> void:
	if phase == Phase.NONE:
		return
	_clock += delta
	if phase != Phase.CHOKE:
		_pose()
	if multiplayer.is_server():
		_decide()


## Every peer: where the body is between the ground and the shoulder, and what his hands do.
func _pose() -> void:
	var rig: GiantRig = _farmer.rig()
	var hold: float = 0.0
	match phase:
		Phase.SCREAM:
			_face_him()
		Phase.GRAB:
			seat.up = smoothstep(LIFT_AFTER, GRAB_SECONDS, _clock)
			hold = smoothstep(0.0, LIFT_AFTER, _clock) * (1.0 - smoothstep(0.75, 1.0, seat.up))
		Phase.RUN:
			seat.up = 1.0
			hold = _leg_hold()
		Phase.PUT:
			seat.up = 1.0 - smoothstep(0.15, PUT_SECONDS, _clock)
			hold = smoothstep(0.1, 0.4, _clock)
		Phase.SHUT:
			hold = 1.0 - smoothstep(0.35, SHUT_SECONDS, _clock)
		Phase.STARTLED:
			seat.up = _slid_from * (1.0 - smoothstep(SLIDES.x, SLIDES.y, _clock))
	seat.shoulder = rig.shoulder()
	seat.hips = rig.hips()
	seat.neck = rig.face()
	seat.upright = 1.0 - rig.crawl()
	rig.carry = smoothstep(0.5, 1.0, seat.up) if phase != Phase.SHUT and seat.pose == CarrySeat.Pose.SHOULDER else 0.0
	rig.reach = hold
	if phase == Phase.SHUT:
		rig.reach_to = _cages.door_at(cage) + Vector3(0.9, 1.1, 0.3)
	elif seat.pose == CarrySeat.Pose.DRAG:
		rig.reach_to = _ankle()
	else:
		# By the waist.
		rig.reach_to = seat.body_place().origin + Vector3.UP
	rig.one_hand = seat.pose == CarrySeat.Pose.DRAG and phase != Phase.SHUT
	if phase == Phase.RUN:
		_farmer.bend = hold * 0.45
	else:
		_farmer.bend = hold * (0.25 if phase == Phase.SHUT else (1.0 - seat.up) * 0.75)


## 0 to 1: his free hand stays on the leg while he runs upright; on all fours he needs both on the ground.
func _leg_hold() -> float:
	return 1.0 - _farmer.rig().crawl() if seat.pose == CarrySeat.Pose.DRAG else 0.0


## The ankle he holds: a lying body has its feet where a standing one has them.
func _ankle() -> Vector3:
	return seat.body_place().origin + Vector3.UP * 0.1


## Every peer: they stand turned to him; their own eyes go to his face.
func _face_him() -> void:
	var to: Vector3 = _farmer.global_position - seat.ground.origin
	var facing: Quaternion = Quaternion(Vector3.UP, atan2(-to.x, -to.z))
	seat.ground.basis = Basis(_found.get_rotation_quaternion().slerp(facing, smoothstep(0.0, FACED_AFTER, _clock)))
	var player: Player = captive()
	if player == null or not player.is_multiplayer_authority():
		return
	var face: Vector3 = _farmer.global_transform * _farmer.rig().face() - seat.eye_place()
	player.set_pitch(lerpf(player.get_pitch(), atan2(face.y, Vector2(face.x, face.z).length()), 0.3))
	player.ease_ride_look(0.3)


func _decide() -> void:
	var player: Player = captive()
	if player == null or player.is_dead or _farmer.state != Zorka.State.HOLD:
		drop()
		return
	match phase:
		Phase.SCREAM:
			if _clock >= SCREAM_SECONDS:
				_apply_phase.rpc(Phase.GRAB)
		Phase.GRAB:
			if _clock >= GRAB_SECONDS:
				_apply_phase.rpc(Phase.RUN)
		Phase.RUN:
			if _dies:
				if _clock >= LAST_DRAG:
					_finish_kill()
			elif _farmer.is_at(gate_point()) or _clock >= RUN_LIMIT:
				_cages.open_for(cage)
				_apply_put.rpc(_cages.bed(cage))
		Phase.PUT:
			if _clock >= PUT_SECONDS:
				_apply_put_down.rpc(_cages.bed(cage))
				_cages.shut_in(peer, cage)
		Phase.SHUT:
			if _clock >= SHUT_SECONDS:
				_end()
		Phase.CHOKE:
			if choke == null or choke.is_over():
				_finish_kill()
		Phase.STARTLED:
			if _clock >= STARTLED_SECONDS:
				_let_slip()


## Host: something burst here, heard so far. True when it makes him let go of whoever he has: once for each of them until a
## checkpoint is loaded, never when the story takes them all or when it is the last time.
func startle(at: Vector3, radius: float, kind: int) -> bool:
	if phase not in STARTLED_IN or is_story or _dies or kind != NoiseSystem.Kind.ITEM or radius < STARTLES_LOUD:
		return false
	var player: Player = captive()
	if player == null or _cages.was_dropped(peer) or _farmer.global_position.distance_to(at) > STARTLES_WITHIN:
		return false
	_apply_startled.rpc(at, _free_spot(player))
	return true


## Every peer: he stops dead, his head goes to the glass, and they slide off him.
@rpc("authority", "call_local", "reliable")
func _apply_startled(at: Vector3, beside: Vector3) -> void:
	burst = at
	_slid_from = seat.up if phase != Phase.SCREAM else 0.0
	if phase != Phase.SCREAM:
		seat.ground.origin = beside
	_set_phase(Phase.STARTLED)
	_farmer.throat.startle()
	WorldSfx.play_at(self, "body_thud", beside, 0.0, 1.0, 26.0)


## Host: they are free and this catch does not count; he turns on whoever threw it.
func _let_slip() -> void:
	var who: int = peer
	var at: Vector3 = burst
	_cages.forgive(who)
	_apply_dropped.rpc(seat.ground.origin)
	_end()
	_farmer.spare(who, SPARED_SECONDS)
	_farmer.turn_on(at)
	slipped.emit(who, at)


## Host: it is done, or he was made to let go when it was too late for them.
func _finish_kill() -> void:
	var who: int = peer
	if DeathDirector.current != null:
		DeathDirector.current.kill(who)
	_cages.catches.erase(who)
	_end(true)


## The place he runs to with them.
func gate_point() -> Vector3:
	return _cages.door_at(cage) + BEFORE_DOOR


@rpc("authority", "call_local", "reliable")
func _apply_phase(next: Phase) -> void:
	_set_phase(next)
	if next == Phase.GRAB:
		_farmer.throat.grab()


@rpc("authority", "call_local", "reliable")
func _apply_put(bed: Vector3) -> void:
	seat.ground = Transform3D(Basis(Vector3.UP, _cages.bed_yaw(cage)), bed)
	_set_phase(Phase.PUT)


## In the cage and on their own feet, looking at him as he bolts it.
@rpc("authority", "call_local", "reliable")
func _apply_put_down(bed: Vector3) -> void:
	_set_phase(Phase.SHUT)
	var player: Player = captive()
	if player != null and player.carrier == seat:
		player.put_down(bed, _cages.bed_yaw(cage))


## Host: his hands are empty, however it ended. Somebody still on the shoulder stands free beside him.
func drop() -> void:
	if not is_on():
		return
	if is_choking() and choke.is_committed():
		_finish_kill()
		return
	var player: Player = captive()
	if player != null and player.carrier == seat:
		_apply_dropped.rpc(_free_spot(player))
	_end()


func _end(killed: bool = false) -> void:
	var who: int = peer
	_dies = false
	_apply_ended.rpc(killed)
	if _farmer.state == Zorka.State.HOLD:
		_farmer.let_go()
	finished.emit(who)


@rpc("authority", "call_local", "reliable")
func _apply_dropped(at: Vector3) -> void:
	var player: Player = captive()
	if player != null and player.carrier == seat:
		player.put_down(at, player.rotation.y)


@rpc("authority", "call_local", "reliable")
func _apply_ended(killed: bool) -> void:
	var player: Player = captive()
	if is_instance_valid(choke):
		if killed:
			choke.let_fall()
			choke.release_giant()
		else:
			choke.cancel()
	choke = null
	# Nobody is left hanging, whatever went missing on the way.
	if player != null and player.carrier == seat:
		player.put_down(_farmer.global_position + Vector3.UP * 0.2, player.rotation.y)
	_set_phase(Phase.NONE)
	peer = 0
	_farmer.rig().rest_hands()
	_farmer.bend = 0.0


## Beside him where a body fits, or where he stands.
func _free_spot(player: Player) -> Vector3:
	for way: Vector3 in [Vector3(0.0, 0.1, 1.1), Vector3(-1.1, 0.1, 0.0), Vector3(1.1, 0.1, 0.0), Vector3(0.0, 0.1, -1.1)]:
		var at: Vector3 = _farmer.global_transform * way
		var between: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(_farmer.global_position + Vector3.UP, at + Vector3.UP, 1, [_farmer.get_rid()])
		if player.fits_at(at) and player.get_world_3d().direct_space_state.intersect_ray(between).is_empty():
			return at
	return _farmer.global_position + Vector3.UP * 0.1


func _on_peer_left(who: int) -> void:
	if holds(who) and multiplayer.is_server():
		_end()


func _send_state(to: int) -> void:
	if multiplayer.is_server() and is_on() and captive() != null:
		_apply_late.rpc_id(to, peer, cage, int(phase), seat.ground, is_choking() and choke.has_turn(), choke.clock if is_choking() else 0.0, seat.pose == CarrySeat.Pose.DRAG)


## Somebody who joins in the middle of it.
@rpc("authority", "reliable")
func _apply_late(who: int, into: int, now: int, ground: Transform3D, turns: bool, since: float, drags: bool = false) -> void:
	peer = who
	cage = into
	seat.ground = ground
	_found = ground.basis
	seat.pose = CarrySeat.Pose.HELD_UP if now == Phase.CHOKE else (CarrySeat.Pose.DRAG if drags else CarrySeat.Pose.SHOULDER)
	_set_phase(now as Phase)
	var player: Player = captive()
	if player != null and phase != Phase.SHUT:
		_hold(player, turns, since)
