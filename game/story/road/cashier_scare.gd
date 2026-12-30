class_name CashierScare
extends Node
## The cashier catches them (S1 in docs/SCARES.md). Nobody at the till, somebody makes for the door with the tape, and the
## shop begins to die: the compressors of the fridges stop one after the other, then the lamps go, once. The glass of the shut door is a mirror
## now, and behind the shoulder in it there is a face. Whoever turns round has him before them, his mouth open further than a mouth opens;
## whoever does not feels a palm on the shoulder. Then the lamps burn, he stands a step away with his mouth shut, an ordinary man, and
## asks where they think they are going. At the till he counts them with his finger, and it does not add up. When they ride
## away the hall goes dark row by row and he stands at the last lit glass.
##
## The host says when (RiversideStory) and keeps the time; every peer plays the same by the seconds since then, and whoever joins later is told
## both and gets no part of the hit. The one it is about (`victim`) sees him from close by; that they have turned
## round is seen on their own machine first, which shows it at once and tells the host. The doors and the players are moved by the host only.

## Host: he speaks, he has said it and stands there, he is behind the counter and has counted.
signal blocked
signal revealed
signal at_counter

enum State { AWAY, CAUGHT, BEHIND, HIT, STANDING, WALKING, COUNTING, AT_COUNTER, LEAVING }

const ID: String = "cashier"
## The door they make for, on the inside (model coordinates, the artist's marker), and the hall before it.
const DOOR_AT: Vector3 = Vector3(1576.8, 9.19, -98.61)
const INSIDE: Vector3 = Vector3(1577.0, 9.19, -99.94)
## Out of this door he has come: it stands open when the lamps burn again.
const WC_AT: Vector3 = Vector3(1572.63, 9.19, -105.55)
const WALK: PackedVector3Array = [
	Vector3(1576.8, 9.19, -98.61), Vector3(1576.45, 9.19, -99.32), Vector3(1577.05, 9.19, -103.0), Vector3(1579.5, 9.19, -103.05),
	Vector3(1581.6, 9.19, -102.95), Vector3(1582.83, 9.19, -102.76), Vector3(1582.95, 9.19, -101.18),
]
const WALK_SPEED: float = 1.7
## The STAFF ONLY gate at the end of the counter gives way to him alone: it swings to the staff's side while he is this
## near its line (metres along his way before and after it), so far (radians). What holds the players back stays shut.
const GATE: String = "azs_gate_staff"
const GATE_BEFORE: float = 1.1
const GATE_AFTER: float = 1.3
const GATE_SWING: float = 0.45
const GATE_ANGLE: float = deg_to_rad(-95.0)

# CAUGHT, in seconds: the compressors, the silence, the dark, and him standing there.
const STOPS: PackedFloat32Array = [0.0, 0.42, 0.84, 1.26]
const SILENT: float = 1.5
const DARK: float = 2.6
const STANDS: float = 3.0
const DOOR_SHUTS: float = 0.35
# BEHIND: his face in the glass comes out of the dark, one hears him, and the palm.
const FACE_COMES: float = 0.45
const DRAWN_AHEAD: float = 0.06
const BREATH: float = 0.3
const GLIMMER_REACH: float = 0.5
const GLIMMER: float = 0.55
const HAND: float = 1.75
## This far off he keeps behind them, and so far round they have to turn to have him before their eyes (radians).
const NEAR_BEHIND: float = 0.66
## Not straight behind: over their shoulder, or the glass would show only themselves (radians).
const ASIDE: float = 0.5
const FACE_LIGHT: Color = Color(1.0, 0.92, 0.8)
const TURNED: float = deg_to_rad(52.0)
# HIT.
const FACE: float = 0.62
const LUNGE: float = 0.07
## So much of the night is left in the hall for the one who has his face before them.
const FACE_NIGHT: float = 0.02
const LUNGE_FROM: float = 0.5
## When his hand turns them round, the scream waits until they face him.
const BY_HAND: float = 0.13
const TREMBLE: float = 0.007
## His head on one side: no man comes at one like that (radians).
const TILT: float = 0.17
const FEET: String = "CashierScare"
# STANDING: a step away, the lamps on, and for a moment nobody says a word.
const STEP_AWAY: float = 1.2
const SPEAKS: float = 0.8
const HAS_SPOKEN: float = 3.3
const SOFT_LIGHT: float = 0.8
# COUNTING.
const COUNT_FROM: float = 0.7
const COUNT_STEP: float = 0.62
## The last one, who is not there, for longer.
const COUNT_LAST: float = 1.5
const COUNT_SAID: float = 2.2
const DOES_NOT_ADD_UP: String = "CS_DOESNT_ADD_UP"
## Arman among the peers he counts, and the one more.
const ARMAN: int = 0
const NOBODY: int = -1
# LEAVING.
const ROWS_OUT: PackedFloat32Array = [0.0, 1.3, 9.5]
const AT_THE_GLASS: Vector3 = Vector3(1575.4, 9.19, -98.27)
const GLASS_WAY: Vector3 = Vector3(-0.139, 0.0, 0.99)
const AS_FAR_AS: float = 13.0
const STILL_SEEN: float = 60.0

const PERSONAL: float = 0.95
const SHAKE_REACH: float = 25.0
const SOUNDS: Array[String] = [
	"cashier_scream", "fridge_stop_0", "fridge_stop_1", "fridge_stop_2", "fridge_stop_3", "lights_out", "breath_behind", "hand_on_shoulder",
	"palms_on_glass", "row_off",
]

var state: State = State.AWAY
## Seconds in the state.
var clock: float = 0.0
## The machine of the one it is about; 0: nobody is left for it.
var victim_id: int = 0
var power: ShopPower
var mirror: DoorMirror
var monitor: TillMonitor

var _cashier: CashierNpc
var _station: Node3D
var _shop_door: Door
var _wc_door: Door
var _narrator: StoryNarrator
var _friend: RoadFriend
var _kit: ScareKit
var _gate: Node3D
var _gate_from: Basis
## The metres of his way to the counter at which he goes through the gate.
var _gate_along: float = 0.0
var _walk: PackedVector3Array
## Where he stands on this machine, in the world.
var _spot: Vector3
## From there he joins his way to the counter: metres to the joint, and how far along the way it is.
var _to_joint: float = 0.0
var _joint: float = 0.0
## Host: who made for the door with unpaid things: they are brought back in, however far they have got.
var _caught: Array[Player] = []
## What has been done once in this state: by the host, and in what is shown and heard here.
var _done: int = 0
var _shown: int = 0
var _by_hand: bool = false
## Nobody turns this player's head for them (the soft mode) and they have not turned it: they see him scream in the glass.
var _is_in_the_glass: bool = false
var _counted: PackedInt32Array = []
var _glimmer: OmniLight3D
var _held: Array[Resource] = []
var _has_feet: bool = false
var _is_ahead: bool = false


static func create(
	level: Node3D, station: Node3D, cashier: CashierNpc, narrator: StoryNarrator, shop_door: Door, wc_door: Door, friend: RoadFriend = null
) -> CashierScare:
	var scare: CashierScare = CashierScare.new()
	scare.name = "CashierScare"
	scare._station = station
	scare._cashier = cashier
	scare._narrator = narrator
	scare._shop_door = shop_door
	scare._wc_door = wc_door
	scare._friend = friend
	scare._kit = ScareKit.of(level)
	scare.power = ShopPower.create(station)
	scare.monitor = TillMonitor.create(station)
	scare.monitor.friend = friend
	scare.mirror = DoorMirror.create(station, _leaf_of(shop_door, station.to_global(INSIDE)))
	scare.mirror.door = shop_door
	level.add_child(scare)
	return scare


## The middle of the shut leaf at the floor, +Z into the shop.
static func _leaf_of(door: Door, inside: Vector3) -> Transform3D:
	var panel: Node3D = door.get_node(^"Panel") as Node3D
	var middle: Vector3 = door.to_global(Vector3(panel.position.x, 0.0, 0.0))
	var out: Vector3 = door.global_basis.z.normalized()
	if out.dot(inside - middle) < 0.0:
		out = -out
	return Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), middle)


func _ready() -> void:
	# After the eyes have moved, before the kit lights the face.
	process_priority = 50
	for point: Vector3 in WALK:
		_walk.append(_station.to_global(point))
	_walk.append(_cashier.counter_floor())
	_take_gate()
	_glimmer = OmniLight3D.new()
	_glimmer.name = "Glimmer"
	_glimmer.visible = false
	_glimmer.omni_range = GLIMMER_REACH
	_glimmer.light_color = Color(0.72, 0.86, 0.84)
	_glimmer.light_volumetric_fog_energy = 0.0
	# Him alone: it hangs between him and the back he stands behind.
	_glimmer.light_cull_mask = TillMonitor.HIS_LAYER
	add_child(_glimmer)
	_held = ScareSounds.warm(SOUNDS)
	_cashier.leave_counter(false)
	multiplayer.peer_connected.connect(_on_peer)


func _exit_tree() -> void:
	_free_the_feet()


## The gate's picture swings; its collision is left where it stands.
func _take_gate() -> void:
	_gate = _station.find_child(GATE, true, false) as Node3D
	if _gate == null:
		push_error("CashierScare: no '%s' in the map" % GATE)
		return
	_gate_from = _gate.basis
	_gate_along = PathWalker.project(_walk, _gate.global_position)
	for body: Node in _gate.find_children("*", "StaticBody3D", true, false):
		var at: Transform3D = (body as Node3D).global_transform
		body.get_parent().remove_child(body)
		body.name = GATE + "_holds"
		_gate.get_parent().add_child(body, true)
		(body as Node3D).global_transform = at


## How far the gate is open (0 to 1) when he has come so many metres.
func gate_share(metres: float) -> float:
	var opens: float = smoothstep(_gate_along - GATE_BEFORE, _gate_along - GATE_BEFORE + GATE_SWING, metres)
	return opens * (1.0 - smoothstep(_gate_along + GATE_AFTER - GATE_SWING, _gate_along + GATE_AFTER, metres))


func _swing_gate(share: float) -> void:
	if _gate != null:
		_gate.basis = Basis(Vector3.UP, GATE_ANGLE * share) * _gate_from


# ---- the host ---------------------------------------------------------------------------------------------

## Seconds from the first compressor to his voice, at the most.
static func longest() -> float:
	return STANDS + HAND + BY_HAND + FACE + SPEAKS


## Host: it begins, for `victim` (who carries the tape to the door); `runners` are all who have unpaid things on them.
func catch_them(runners: Array[Player] = [], victim: Player = null) -> void:
	if not multiplayer.is_server() or state != State.AWAY:
		return
	_caught = runners
	_shop_door.lock(true)
	_shop_door.swing(false, _station.to_global(DOOR_AT), DOOR_SHUTS)
	var whom: Player = victim if victim != null else _next_victim()
	_apply_state.rpc(int(State.CAUGHT), 0.0, whom.get_multiplayer_authority() if whom != null else 0, Vector3.ZERO)
	_tell_director(true)


## Host: he goes to the till.
func walk_to_counter() -> void:
	if multiplayer.is_server() and state == State.STANDING:
		_apply_state.rpc(int(State.WALKING), 0.0, 0, _spot)


## Host: all this is over (a saved game): he stands behind the counter and both doors are free.
func skip() -> void:
	if not multiplayer.is_server():
		return
	if state not in [State.AWAY, State.AT_COUNTER, State.LEAVING]:
		_tell_director(false)
	_shop_door.lock(false)
	_wc_door.lock(false)
	_apply_state.rpc(int(State.AT_COUNTER), 0.0, 0, Vector3.ZERO)


## Host: they ride away. Once all of them are far enough off, and one of them near enough to see it, the hall goes dark.
func watch_them_leave(team: Array[Player]) -> void:
	if state != State.AT_COUNTER or team.is_empty():
		return
	var door: Vector3 = _station.to_global(DOOR_AT)
	var far: Callable = func(player: Player) -> bool: return player.global_position.distance_to(door) >= AS_FAR_AS
	var sees: Callable = func(player: Player) -> bool: return player.global_position.distance_to(door) <= STILL_SEEN
	if team.all(far) and team.any(sees):
		_shop_door.lock(true)
		_apply_state.rpc(int(State.LEAVING), 0.0, 0, Vector3.ZERO)


func _on_peer(peer_id: int) -> void:
	if multiplayer.is_server() and state != State.AWAY:
		_apply_state.rpc_id(peer_id, int(state), maxf(clock, 0.01), victim_id, _spot)


func _tell_director(begins: bool) -> void:
	var director: ScareDirector = ScareDirector.of(get_parent())
	if director == null:
		return
	if begins:
		director.story_scare(ID, victim_id, ScareRhythm.Way.BEHIND, &"face")
	else:
		director.story_scare_over()


## Host: whoever stands nearest to the door inside: for when nobody has it, or the one who had it is gone.
func _next_victim() -> Player:
	var door: Vector3 = _station.to_global(DOOR_AT)
	var best: Player = null
	for player: Player in Graybox.players(get_tree()):
		if _is_in_the_hall(player) and (best == null or player.global_position.distance_to(door) < best.global_position.distance_to(door)):
			best = player
	return best


func _is_in_the_hall(player: Player) -> bool:
	var at: Vector3 = _station.to_local(player.global_position)
	return at.z < DOOR_AT.z + 0.4 and at.z > -108.0 and at.x > 1569.0 and at.x < 1584.0 and absf(at.y - DOOR_AT.y) < 2.0


func _host_tick() -> void:
	match state:
		State.CAUGHT:
			if _done == 0 and clock >= DARK + 0.1:
				_done = 1
				_gather_them()
			if clock >= STANDS:
				_stand_behind()
		State.BEHIND:
			if _victim() == null:
				_stand_behind()
			elif clock >= HAND:
				_apply_hit.rpc(true)
		State.HIT:
			if clock >= FACE + (BY_HAND if _by_hand else 0.0) or _victim() == null:
				_come_to_light()
		State.STANDING:
			if _done == 0 and clock >= SPEAKS:
				_done = 1
				blocked.emit()
			if _done == 1 and clock >= HAS_SPOKEN:
				_done = 2
				revealed.emit()


## Host: in the dark, whoever has run out with something or stands in the doorway stands inside again, before the glass.
func _gather_them() -> void:
	_shop_door.swing(false, _station.to_global(DOOR_AT), 0.0)
	_wc_door.lock(false)
	_wc_door.swing(true, _station.to_global(WC_AT), DOOR_SHUTS)
	var number: int = 0
	for player: Player in Graybox.players(get_tree()):
		var local: Vector3 = _station.to_local(player.global_position)
		var in_the_door: bool = Vector2(local.x - DOOR_AT.x, local.z - DOOR_AT.z).length() < 1.3 and local.z > DOOR_AT.z
		if in_the_door or _caught.has(player) and local.z > DOOR_AT.z:
			var to: Vector3 = _station.to_global(INSIDE + Vector3(0.6 * number, 0.1, 0.0))
			TeamPatience.bring(player, to, PathWalker.yaw_of(_station.to_global(DOOR_AT) - to))
			number += 1


## Host: he is there, behind the back of the one it is about; with nobody left for it he only stands at the door.
func _stand_behind() -> void:
	var whom: Player = _victim()
	if whom == null:
		whom = _next_victim()
	if whom == null:
		_come_to_light()
		return
	var back: Vector3 = _flat(whom.view_transform().basis.z).rotated(Vector3.UP, ASIDE)
	_apply_state.rpc(int(State.BEHIND), 0.0, whom.get_multiplayer_authority(), _free_place(whom, back, NEAR_BEHIND))


## Host: a step away from them, where there is room for a man.
func _come_to_light() -> void:
	var whom: Player = _victim()
	var at: Vector3 = _station.to_global(DOOR_AT)
	if whom != null:
		at = _free_place(whom, _flat(_spot - whom.global_position), STEP_AWAY)
	_apply_state.rpc(int(State.STANDING), 0.0, victim_id if whom != null else 0, at)


## So far from somebody in this direction, or as near to it as there is room; on the floor of the hall.
func _free_place(whom: Player, way: Vector3, away: float) -> Vector3:
	var from: Vector3 = whom.global_position
	for turn: float in [0.0, 0.35, -0.35, 0.7, -0.7, 1.1, -1.1]:
		var at: Vector3 = from + way.rotated(Vector3.UP, turn) * away
		if _is_in_the_open(from, at):
			return Vector3(at.x, _station.to_global(DOOR_AT).y, at.z)
	var near: Vector3 = from + way * minf(away, 0.45)
	return Vector3(near.x, _station.to_global(DOOR_AT).y, near.z)


func _is_in_the_open(from: Vector3, to: Vector3) -> bool:
	var way: Vector3 = (to - from).normalized() * 0.25
	for height: float in [0.6, 1.4]:
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from + Vector3.UP * height, to + way + Vector3.UP * height, 1)
		if not _cashier.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			return false
	return true


func _flat(way: Vector3) -> Vector3:
	var flat: Vector3 = Vector3(way.x, 0.0, way.z)
	return flat.normalized() if flat.length() > 0.01 else Vector3.BACK


## Host: everybody alive in the hall, Arman, and one more.
func _count_them() -> void:
	var ids: PackedInt32Array = []
	var team: Array[Player] = Graybox.players(get_tree()).filter(_is_in_the_hall)
	var till: Vector3 = _cashier.global_position
	team.sort_custom(func(one: Player, other: Player) -> bool: return one.global_position.distance_to(till) > other.global_position.distance_to(till))
	for player: Player in team:
		ids.append(player.get_multiplayer_authority())
	if _friend != null:
		ids.append(ARMAN)
	ids.append(NOBODY)
	_apply_counting.rpc(ids)


# ---- the one it is about ------------------------------------------------------------------------------------

func _victim() -> Player:
	for player: Player in Graybox.players(get_tree()):
		if player.get_multiplayer_authority() == victim_id:
			return player
	return null


func is_mine() -> bool:
	return victim_id != 0 and victim_id == multiplayer.get_unique_id()


## From the one it is about: they have turned round and have him before their eyes.
@rpc("any_peer", "call_remote", "reliable")
func _request_turned() -> void:
	if multiplayer.is_server() and state == State.BEHIND and multiplayer.get_remote_sender_id() == victim_id:
		_apply_hit.rpc(false)


func _has_turned() -> bool:
	var whom: Player = _victim()
	if whom == null:
		return false
	var view: Transform3D = whom.view_transform()
	return _flat(-view.basis.z).angle_to(_flat(_spot - view.origin)) < TURNED


# ---- every peer -------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_state(next: int, seconds: float, whom: int, at: Vector3) -> void:
	# Somebody who joins in the middle has the end of it, not the hit.
	var is_late: bool = seconds > 0.0
	state = next as State
	clock = seconds
	victim_id = whom
	_done = 0
	_shown = 0
	_spot = at
	_by_hand = false
	_is_in_the_glass = false
	_end_of_hit()
	match state:
		State.CAUGHT:
			# A guest who comes now hears no compressor: the dark comes for them as well.
			_shown = STOPS.size() if is_late else 0
			_cashier.leave_counter(false)
		State.BEHIND:
			_put_him(true)
			_cut_the_light()
			mirror.switch(true)
		State.HIT:
			_shown = 1 if is_late else 0
			_put_him(true)
			_cut_the_light()
		State.STANDING:
			_put_him(true)
			_show_light(is_late)
			# The lamps hang behind him: enough light from the front that one sees an ordinary tired face.
			_glimmer.visible = true
			_glimmer.omni_range = 1.5
			_glimmer.light_energy = 0.55
			_glimmer.global_position = _cashier.face.middle() + _way_to_victim() * 0.55 + Vector3.UP * 0.25
		State.WALKING:
			_put_him(true)
			_show_light(is_late)
			_join_the_way()
		State.COUNTING, State.AT_COUNTER, State.LEAVING:
			_stand_at_counter()
			_choke_the_camera(false)
			monitor.switch(true)
			power.give_back()
			if state == State.LEAVING:
				monitor.show_as(TillMonitor.Shows.DARK)


@rpc("authority", "call_local", "reliable")
func _apply_counting(ids: PackedInt32Array) -> void:
	_apply_state(int(State.COUNTING), 0.0, 0, Vector3.ZERO)
	_counted = ids


## Every peer; on the machine of the one it is about it may run already.
@rpc("authority", "call_local", "reliable")
func _apply_hit(by_hand: bool) -> void:
	if state != State.BEHIND:
		return
	state = State.HIT
	clock = 0.0
	_shown = 0
	_by_hand = by_hand
	_glimmer.visible = false
	_cashier.face.glint(0.0)
	_kit.hide_screen(FACE + BY_HAND + 0.4)
	_kit.cut_off("breath_behind")
	if by_hand and is_mine():
		_kit.hit("hand_on_shoulder", _kit.eye().global_position + _flat(_spot - _kit.eye().global_position) * 0.25)
	if is_mine():
		_hold_the_feet()
		var is_turned: bool = _kit.seize(ID, _face_goal(0.4), FACE + (BY_HAND if by_hand else 0.0))
		_is_in_the_glass = by_hand and not is_turned
	if not by_hand:
		_scream()


func _scream() -> void:
	_shown = 1
	_cashier.face.scream()
	_cashier.lunge()
	var at: Vector3 = _cashier.face.middle()
	if is_mine():
		# Nothing is lit but the face: the red of the sign has gone too.
		if not _is_in_the_glass:
			mirror.switch(false)
			power.dim(FACE_NIGHT)
		_kit.hit("cashier_scream")
		_kit.tear()
		_kit.jolt(0.65)
	else:
		_kit.hit("cashier_scream", at)
		_shake(0.35, at)


## The lamps, and the one light of theirs that hangs in the middle of the hall: it would show everything.
func _cut_the_light() -> void:
	power.cut()
	monitor.switch(false)
	_choke_the_camera(true)


func _choke_the_camera(on: bool) -> void:
	if is_instance_valid(_friend) and _friend.camcorder is ArmanCamcorder:
		(_friend.camcorder as ArmanCamcorder).choke(on)


func _show_light(is_late: bool) -> void:
	_choke_the_camera(false)
	monitor.switch(true)
	if power.is_on:
		return
	power.give_back(SOFT_LIGHT if ScareKit.is_soft() else 0.0)
	if not is_late:
		_kit.hit("lights_on", power.row_place(1), 0.0, 30.0)
		_kit.aftermath()
	_kit.show_screen()


## The dark, the mirror, the face and the held feet are over.
func _end_of_hit() -> void:
	if state != State.BEHIND:
		mirror.switch(false)
	_glimmer.visible = false
	_glimmer.omni_range = GLIMMER_REACH
	_kit.dark()
	_cashier.face.rest()
	_cashier.face.glint(0.0)
	_cashier.rest_arms()
	_cashier.figure.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	_cashier.stare.follows = false
	_cashier.stare.at = Vector3.INF
	_free_the_feet()


func _hold_the_feet() -> void:
	var own: Player = _kit.own()
	if own != null and not own.feet_locked:
		own.feet_locked = true
		_has_feet = true


func _free_the_feet() -> void:
	if _has_feet and is_instance_valid(_kit) and _kit.is_inside_tree() and _kit.own() != null:
		_kit.own().feet_locked = false
	_has_feet = false


## He is shown where `_spot` says, his face to the one it is about.
func _put_him(shown: bool) -> void:
	_cashier.leave_counter(shown)
	_cashier.place_figure(_spot, _way_to_victim(), state != State.STANDING)
	_cashier.figure.reset_physics_interpolation()
	_cashier.gait.on_foot = false
	_cashier.stare.follows = state == State.STANDING
	_cashier.stare.settle()


func _way_to_victim() -> Vector3:
	var whom: Player = _victim()
	if whom != null:
		return _flat(whom.global_position - _spot)
	return _flat(_station.to_global(INSIDE) - _spot) if _spot.distance_to(_station.to_global(INSIDE)) > 0.1 else Vector3.BACK


func _stand_at_counter() -> void:
	_cashier.return_to_counter()
	_cashier.figure.reset_physics_interpolation()
	_cashier.hide_from_monitor(true)
	_cashier.stare.follows = true
	_cashier.hush_him(state == State.COUNTING)
	monitor.show_as(TillMonitor.Shows.TILL)
	_swing_gate(0.0)


func _physics_process(delta: float) -> void:
	if state == State.AWAY or state == State.AT_COUNTER:
		return
	clock += delta
	match state:
		State.CAUGHT:
			_show_dying()
		State.BEHIND:
			_show_behind()
		State.WALKING:
			_show_walking()
		State.COUNTING:
			_show_counting()
		State.LEAVING:
			_show_leaving()
	if multiplayer.is_server():
		_host_tick()


## The face goes with the eyes of the one it is about, frame by frame.
func _process(_delta: float) -> void:
	if state == State.HIT:
		_show_hit()


func _show_dying() -> void:
	while _shown < STOPS.size() and clock >= STOPS[_shown]:
		power.stop_compressor(_shown, _kit)
		_shown += 1
	if _shown == STOPS.size() and clock >= SILENT:
		_shown += 1
		_kit.hush(ScareKit.HUSH_DOWN, 12.0)
	if _shown == STOPS.size() + 1 and clock >= DARK:
		_shown += 1
		_kit.hit("lights_out", power.row_place(1))
		_kit.hide_screen(STANDS - DARK + HAND + FACE + 1.0)
		_cut_the_light()
		mirror.switch(true)


## Before his face; for a friend who looks on, on their side of it, and it comes round to them.
func _lit_from(facing: Vector3) -> Vector3:
	var eye: Camera3D = _kit.eye()
	if is_mine() or eye == null:
		return facing
	_cashier.stare.at = eye.global_position
	return (facing + _flat(eye.global_position - _spot)).normalized() if facing.dot(_flat(eye.global_position - _spot)) > -0.95 else facing


## In the first moments of the dark, when nothing can be seen yet, all that the hit will show is drawn once: what a card
## draws for the first time takes it two frames, and those are not to fall on the scream.
func _draw_it_ahead() -> void:
	var is_ahead: bool = clock < DRAWN_AHEAD and is_mine() and _kit.eye() != null
	if is_ahead:
		_cashier.face.ready_the_scream()
		_kit.light_face(_cashier.face.middle(), _kit.eye().global_position, 0.001, Color.WHITE, true)
	elif _is_ahead:
		_cashier.face.rest()
		_kit.dark()
	_is_ahead = is_ahead


func _show_behind() -> void:
	_draw_it_ahead()
	var whom: Player = _victim()
	if whom != null:
		# He keeps behind them as they go, and never comes round with them.
		var away: Vector3 = _spot - whom.global_position
		away.y = 0.0
		if away.length() > NEAR_BEHIND:
			var at: Vector3 = whom.global_position + away.normalized() * NEAR_BEHIND
			_spot = Vector3(at.x, _spot.y, at.z)
	_cashier.place_figure(_spot, _way_to_victim(), true)
	_cashier.gait.on_foot = false
	# Two points and a pale oval: hardly any light, right before his face.
	var facing: Vector3 = _way_to_victim()
	_glimmer.visible = true
	_glimmer.global_position = _cashier.face.middle() + _lit_from(facing) * 0.26 + Vector3.DOWN * 0.1
	_glimmer.light_energy = GLIMMER * smoothstep(0.0, FACE_COMES, clock)
	_cashier.face.glint(smoothstep(0.0, FACE_COMES, clock))
	if _shown == 0 and clock >= BREATH:
		_shown = 1
		if is_mine():
			_kit.hit("breath_behind", _cashier.face.middle(), 0.0, 6.0)
	if is_mine() and _has_turned():
		if multiplayer.is_server():
			_apply_hit.rpc(false)
		else:
			_request_turned.rpc_id(1)
			_apply_hit(false)


## Where the middle of his face is to be: on the side he stood at, at the height of the eyes, this far from them.
func _face_goal(away: float) -> Vector3:
	var eye: Camera3D = _kit.eye()
	return eye.global_position + _flat(_spot - eye.global_position) * away + Vector3.DOWN * 0.012


func _show_hit() -> void:
	if _shown == 0 and clock >= BY_HAND:
		_scream()
	var whom: Player = _victim()
	if whom == null:
		return
	var body: Node3D = _cashier.figure
	body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var facing: Vector3 = _way_to_victim()
	body.global_transform = Transform3D(Basis(facing, TILT) * Basis(Vector3.UP, atan2(facing.x, facing.z)), _spot)
	var eye: Vector3 = whom.view_transform().origin
	if is_mine() and _kit.eye() != null and not _is_in_the_glass:
		# In their face, as large as this screen has to have it.
		var since: float = clampf((clock - (BY_HAND if _by_hand else 0.0)) / LUNGE, 0.0, 1.0)
		var away: float = _kit.face_distance(CashierFace.HEIGHT) + CashierFace.MIDDLE.z * 0.5 + LUNGE_FROM * (1.0 - since)
		var tremble: Vector3 = Vector3(sin(clock * 83.0), cos(clock * 71.0), 0.0) * TREMBLE * (0.0 if ScareKit.is_soft() else 1.0)
		var goal: Vector3 = _face_goal(away)
		eye = _kit.eye().global_position
		body.global_position += goal - _cashier.face.middle() + body.global_basis * tremble
		_kit.keep_eyes_on(goal)
	elif _is_in_the_glass:
		# At them through the glass, and lit from there.
		eye = Vector3(mirror.global_position.x, eye.y, mirror.global_position.z)
	_cashier.stare.at = eye
	_cashier.stare.settle()
	if not is_mine():
		_cashier.grab_at(eye)
	if _shown > 0:
		if _is_in_the_glass:
			_kit.light_face(_cashier.face.middle(), eye, 1.0, FACE_LIGHT, false, TillMonitor.HIS_LAYER)
		else:
			_kit.light_face(_cashier.face.middle(), eye)


func _join_the_way() -> void:
	var from: Vector3 = _spot
	_joint = 0.0
	var best: float = INF
	for index: int in WALK.size() - 1:
		var at: Vector3 = _walk[index]
		if from.distance_to(at) < best and _is_in_the_open(from, at):
			best = from.distance_to(at)
			_joint = PathWalker.length(_walk.slice(0, index + 1))
	_to_joint = from.distance_to(PathWalker.point_at(_walk, _joint))


func _show_walking() -> void:
	var metres: float = clock * WALK_SPEED
	var along: float = _joint + metres - _to_joint
	if along >= PathWalker.length(_walk):
		if multiplayer.is_server():
			_count_them()
		return
	_swing_gate(gate_share(along))
	if metres < _to_joint:
		var joint: Vector3 = PathWalker.point_at(_walk, _joint)
		_cashier.place_figure(_spot.lerp(joint, metres / _to_joint), joint - _spot, false)
	else:
		_cashier.place_figure(PathWalker.point_at(_walk, along), PathWalker.heading_at(_walk, along), false)


## Seconds until he has counted so many.
func _count_ends() -> float:
	return COUNT_FROM + COUNT_STEP * (_counted.size() - 1) + COUNT_LAST


func _show_counting() -> void:
	var ends: float = _count_ends() if not _counted.is_empty() else 0.0
	var index: int = clampi(int((clock - COUNT_FROM) / COUNT_STEP), 0, maxi(_counted.size() - 1, 0))
	if clock >= COUNT_FROM and clock < ends + 0.3 and not _counted.is_empty():
		var goal: Vector3 = _place_of(index)
		var last: Vector3 = _place_of(maxi(index - 1, 0))
		var into: float = clampf((clock - COUNT_FROM - COUNT_STEP * index) / 0.16, 0.0, 1.0)
		var at: Vector3 = last.lerp(goal, smoothstep(0.0, 1.0, into))
		_cashier.point_at(at, smoothstep(0.0, 0.25, clock - COUNT_FROM) * (1.0 - smoothstep(ends, ends + 0.3, clock)))
		_cashier.stare.at = goal
	elif _shown == 0 and clock >= ends:
		_shown = 1
		_cashier.point_at(Vector3.ZERO, 0.0)
		_cashier.stare.at = Vector3.INF
		if multiplayer.is_server():
			_cashier.say(DOES_NOT_ADD_UP)
	if multiplayer.is_server() and clock >= ends + COUNT_SAID:
		_apply_state.rpc(int(State.AT_COUNTER), 0.0, 0, Vector3.ZERO)
		_tell_director(false)
		at_counter.emit()


## The breast of the one he counts; the last is nobody: past the shoulder of the one before.
func _place_of(index: int) -> Vector3:
	var id: int = _counted[index]
	if id == ARMAN and _friend != null:
		return _friend.global_position + Vector3.UP * 1.3
	for player: Player in Graybox.players(get_tree()):
		if player.get_multiplayer_authority() == id:
			return player.global_position + Vector3.UP * 1.3
	for player: Player in Graybox.players(get_tree()):
		if _is_in_the_hall(player):
			var way: Vector3 = _flat(player.global_position - _cashier.global_position)
			return player.global_position + way * 1.2 + way.cross(Vector3.UP) * 0.75 + Vector3.UP * 1.35
	return _station.to_global(INSIDE) + Vector3.UP * 1.35


func _show_leaving() -> void:
	while _shown < ROWS_OUT.size() and clock >= ROWS_OUT[_shown]:
		power.row_out(_shown)
		_kit.hit("row_off", power.row_place(_shown), 0.0, 60.0)
		_shown += 1
		if _shown == 2:
			_go_to_the_glass()
	if _shown >= 2 and _shown < ROWS_OUT.size():
		_light_him_at_the_glass()
	elif _shown == ROWS_OUT.size():
		_shown += 1
		_glimmer.visible = false
		_cashier.rest_arms()
		_cashier.leave_counter(false)


func _go_to_the_glass() -> void:
	_cashier.leave_counter(true)
	_cashier.hide_from_monitor(false)
	_cashier.stare.follows = false
	_cashier.stare.at = Vector3.INF
	_cashier.place_figure(_station.to_global(AT_THE_GLASS), _station.global_basis * GLASS_WAY, false)
	_cashier.figure.reset_physics_interpolation()
	_cashier.gait.on_foot = false
	_cashier.press_on_glass()
	_kit.hit("palms_on_glass", _station.to_global(AT_THE_GLASS) + Vector3.UP * 1.4, 2.0, 60.0)


func _light_him_at_the_glass() -> void:
	_glimmer.visible = true
	_glimmer.global_position = _cashier.face.middle() + _station.global_basis * GLASS_WAY * 0.35 + Vector3.UP * 0.2
	_glimmer.light_energy = 0.7


func _shake(amount: float, at: Vector3) -> void:
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority():
			player.shake(amount * clampf(1.0 - player.global_position.distance_to(at) / SHAKE_REACH, 0.0, 1.0))
