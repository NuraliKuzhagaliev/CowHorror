class_name RoadFriend
extends ScriptedMover
## The friend who travels with the group on the riverside road: on his bike along a path, then on foot. The host
## moves him (ScriptedMover); every peer picks his clip from how fast he is seen to move. On foot he is solid, so
## nobody stands inside him.

const GROUP: StringName = &"road_friends"
const BIKE_NODE: String = "BikeModel"
const PARKED_NODE: String = "ParkedBike"
## Above this he runs (m/s).
const RUN_FROM: float = 2.6
const BODY_RADIUS: float = 0.3
const BODY_HEIGHT: float = 1.7
## On foot his body never comes nearer to a player's middle than this (metres): arms are wider than capsules.
const CLEAR: float = 0.75

const WALKED_NODE: String = "WalkedBike"
## The side of him the walked bike is on (+1 his right).
const WALKED_SIDE: int = 1
## The riding clip sits upright: leaning this far (radians) his hands get to the bars.
const RIDE_LEAN: float = deg_to_rad(20.0)
## A torch in his hand is held at the height of his eyes and points this far down (radians).
const TORCH_EYE: float = 1.6
const TORCH_PITCH: float = -0.2
## Filming, he turns the camcorder to the nearest of the others within this reach (metres), at most this far round from
## where his chest faces (radians). Standing, his whole body turns after somebody further round; walking, whoever is not
## ahead of him is not filmed. With nobody to film he pans slowly from side to side.
const FILM_REACH: float = 30.0
const FILM_TURN: float = 0.6
const FILM_AHEAD: float = 1.1
const FILM_SWEEP: float = 0.45
const FILM_SWEEP_RATE: float = 0.45
## How quickly the camcorder follows (per second), and the fastest his body and the camcorder turn (radians a second).
const FILM_FOLLOW: float = 5.0
const FILM_TURN_SPEED: float = 2.2
## He stays on the one he films until another is nearer by this much (metres).
const FILM_KEEP: float = 1.5
## Seconds for his arms to come up to the camcorder, the bars or a door, and to come down.
const ARM_SECONDS: float = 0.35
## Riding or walking his bike he has both hands on the bars: the camcorder stands on the rear rack of his bike, its lens back at those who ride behind him.
const CAMERA_KIND: StringName = &"camcorder"
const REAR_MOUNT: Transform3D = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.06), Vector3(0.0, 0.81, 0.58))

var body: ArmanNpc
var is_riding: bool = true
## On foot, rolling his bike by the handlebar.
var is_walking_bike: bool = false

## A scene moves and poses him now (TreeTaking): he no longer follows his path, his pace or the players around him.
var is_taken: bool = false
## What he does while he stands (a clip of `ArmanNpc`).
var idle_clip: StringName = &"idle"

## Where his right hand goes (a door's handle), in the world; INF: nowhere.
var reach: Vector3 = Vector3.INF
## He films with the camcorder in his hand (every peer turns it the same way from what it sees).
var films: bool = false
## How the tyres of his bike are, ridden, walked or parked.
var tyres: HeroBike.Tyres = HeroBike.Tyres.WHOLE
## The camcorder he films with (`carry_camera`): in his right hand on foot, on the rear rack while he rides.
var camcorder: Node3D

var _walked: HeroBike
var _walked_box: CollisionShape3D
var _pose: InteractionPose
var _skeleton: Skeleton3D

var _bike: HeroBike
var _solid: CollisionShape3D
var _last: Vector3
var _pace: float = 0.0
var _film_yaw: float = 0.0
var _film_pitch: float = TORCH_PITCH
var _film_clock: float = 0.0
## Whom he films, and how far round his body stands from the way he goes (radians).
var _filmed: Player
var _body_yaw: float = 0.0
var _head: HeadLook
var _push_weight: float = 0.0
var _reach_weight: float = 0.0
var _reach_last: Vector3 = Vector3.ZERO


func _ready() -> void:
	super()
	add_to_group(GROUP)
	_bike = HeroBike.spawn(HeroBike.Colour.ARMAN)
	_bike.name = BIKE_NODE
	add_child(_bike)
	_bike.set_stand(false)
	RideMarkers.add_bike(_bike)
	BikeLamp.add_to(_bike)
	LimbAnimator.attach(_bike, self, LimbAnimator.Kind.BICYCLE)
	body = ArmanNpc.new()
	body.name = "Body"
	add_child(body)
	var solid: AnimatableBody3D = AnimatableBody3D.new()
	solid.name = "Solid"
	solid.sync_to_physics = false
	solid.collision_mask = 0
	_solid = CollisionShape3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = BODY_RADIUS
	capsule.height = BODY_HEIGHT
	_solid.shape = capsule
	_solid.position.y = BODY_HEIGHT / 2.0
	_solid.disabled = true
	solid.add_child(_solid)
	_walked_box = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = BikePush.BOX_SIZE
	_walked_box.shape = box
	_walked_box.position = Vector3(WALKED_SIDE * BikePush.SIDE, BikePush.BOX_HEIGHT, BikePush.ALONG)
	_walked_box.disabled = true
	solid.add_child(_walked_box)
	add_child(solid)
	_walked = HeroBike.spawn(HeroBike.Colour.ARMAN)
	_walked.name = WALKED_NODE
	_walked.position = Vector3(WALKED_SIDE * BikePush.SIDE, 0.0, BikePush.ALONG)
	_walked.rotation.z = WALKED_SIDE * BikePush.LEAN
	_walked.visible = false
	add_child(_walked)
	_walked.set_stand(false)
	RideMarkers.add_bike(_walked)
	BikeLamp.add_to(_walked)
	LimbAnimator.attach(_walked, self, LimbAnimator.Kind.BICYCLE)
	# His hands go onto the handlebar the way a player's do.
	_skeleton = body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_pose = InteractionPose.new()
	_pose.name = "InteractionPose"
	_pose.rig = RigMeasure.from_skeleton(_skeleton)
	_skeleton.add_child(_pose)
	# The head goes after the camcorder (a modifier after the arms').
	_head = HeadLook.new()
	_head.name = "HeadLook"
	_head.flip_pitch = true
	_skeleton.add_child(_head)
	_last = global_position


func _physics_process(delta: float) -> void:
	if not is_taken:
		super(delta)


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	# Even while a scene poses him the camcorder in his hand keeps turning to the others.
	_aim_camera(delta)
	if is_taken:
		return
	_place_camera(delta)
	var moved: float = (global_position - _last).length() / delta
	_last = global_position
	# A jump is a placement, not a step.
	_pace = lerpf(_pace, moved if moved < 12.0 else 0.0, clampf(delta * 8.0, 0.0, 1.0))
	var targets: PoseTargets = PoseTargets.new()
	if is_riding:
		# The clip leaves his hands over the bars: they take hold of the grips.
		InteractionDriver.hold_handlebar(_pose.rig, _skeleton, _bike, 0, 1.0, targets)
		targets.lean_pitch = RIDE_LEAN
		targets.shoulder_shift = [InteractionDriver.REACH_SHOULDER, InteractionDriver.REACH_SHOULDER]
		_pose.targets = targets
		return
	_pose_reach(delta, targets)
	_push_weight = move_toward(_push_weight, 1.0 if is_walking_bike else 0.0, delta / ARM_SECONDS)
	if is_walking_bike:
		InteractionDriver.hold_handlebar(_pose.rig, _skeleton, _walked, WALKED_SIDE, smoothstep(0.0, 1.0, _push_weight), targets)
	else:
		# Rolling a bike he is not stepped aside: the bike and his hands stay together.
		_step_around()
	_pose.targets = targets
	var clip: StringName = idle_clip
	if _pace > RUN_FROM:
		# On foot he only ever runs from something.
		clip = ArmanNpc.CLIP_PANIC
	elif _pace > 0.25:
		clip = &"walk"
	if body.current_clip() != clip and (clip != idle_clip or body.current_clip() != &"talk"):
		body.play(clip)


## His right hand on its way to `reach`, there, or on its way back.
func _pose_reach(delta: float, targets: PoseTargets) -> void:
	if reach.is_finite():
		_reach_last = reach
	_reach_weight = move_toward(_reach_weight, 1.0 if reach.is_finite() else 0.0, delta / ARM_SECONDS)
	if _reach_weight <= 0.0:
		return
	targets.arm_weight[PoseTargets.RIGHT] = smoothstep(0.0, 1.0, _reach_weight)
	targets.arm_target[PoseTargets.RIGHT] = _pose.rig.world_to_canon(_skeleton) * _reach_last
	targets.arm_in_spine[PoseTargets.RIGHT] = false


## Every peer, for the players as it sees them: the body swings out round anyone in the way, so it is never
## drawn inside them, whoever simulates that player. The path itself (and where he ends up) stays the host's.
func _step_around() -> void:
	var right: Vector3 = global_basis.x
	var ahead: Vector3 = global_basis.z
	var shift: float = 0.0
	for player: Player in Graybox.players(get_tree()):
		var away: Vector3 = global_position - player.global_position
		if absf(away.y) > BODY_HEIGHT:
			continue
		away.y = 0.0
		var along: float = away.dot(ahead)
		var aside: float = away.dot(right)
		if absf(along) >= CLEAR or absf(aside) >= CLEAR:
			continue
		var side: float = -1.0 if aside < 0.0 else 1.0
		var need: float = sqrt(CLEAR * CLEAR - along * along) - absf(aside)
		if need <= 0.0:
			continue
		# A wall on that side: go round the other way.
		if _is_walled(right * side * (need + BODY_RADIUS)):
			side = -side
			need = sqrt(CLEAR * CLEAR - along * along) + absf(aside)
		if absf(side * need) > absf(shift):
			shift = side * need
	body.position = Vector3(shift, 0.0, 0.0)
	_solid.position = Vector3(shift, BODY_HEIGHT / 2.0, 0.0)


func _is_walled(reach: Vector3) -> bool:
	var from: Vector3 = global_position + Vector3.UP * 0.9
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + reach, 1)
	var skip: Array[RID] = [(get_node(^"Solid") as AnimatableBody3D).get_rid()]
	for player: Player in Graybox.players(get_tree()):
		skip.append(player.get_rid())
	query.exclude = skip
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Every peer: a torch (its front to -Z) goes into his right hand and stays there, held out before him where he looks;
## null takes it out of the hand (whoever placed it moves it from then on).
func hold_torch(torch: Node3D) -> void:
	if torch == null:
		_pose.hands = null
		return
	_hold(torch, ItemGrip.torch(ItemGrip.bounds_of(torch)), 1.0)


func _hold(thing: Node3D, grip: ItemGrip, amount: float) -> void:
	var hands: HeldHands = HeldHands.new()
	hands.torch = thing
	hands.torch_grip = grip
	hands.torch_amount = amount
	hands.view = _torch_view
	_pose.hands = hands


## Every peer: he has this camcorder with him from now on (null: it is no longer his to place).
func carry_camera(held: Node3D) -> void:
	if held == null and camcorder != null:
		_pose.hands = null
	camcorder = held
	_place_camera(0.0)


func _place_camera(delta: float) -> void:
	if camcorder == null:
		return
	var in_hand: bool = _pose.hands != null and _pose.hands.torch == camcorder
	if is_riding or is_walking_bike:
		if in_hand:
			_pose.hands = null
		camcorder.visible = true
		var bike: HeroBike = _bike if is_riding else _walked
		camcorder.global_transform = RigMeasure.shown(bike) * REAR_MOUNT
	elif not in_hand:
		var grip: ItemGrip = ItemGrip.make(CAMERA_KIND, ItemGrip.bounds_of(camcorder))
		# It films what he looks at, up and down too.
		grip.aims = true
		_hold(camcorder, grip, 0.0)
	else:
		_pose.hands.torch_amount = move_toward(_pose.hands.torch_amount, 1.0, delta / ARM_SECONDS)


## Where his eyes are and look, for what is in his hand: from the body as it is drawn this frame, so the hand never lags
## behind it or runs ahead.
func _torch_view() -> Transform3D:
	var shown: Transform3D = RigMeasure.shown(_skeleton)
	var ahead: Vector3 = shown.basis * _pose.rig.to_skeleton(Vector3.FORWARD)
	var yaw: float = atan2(-ahead.x, -ahead.z)
	return Transform3D(Basis.from_euler(Vector3(_film_pitch, yaw + _film_yaw, 0.0)), shown.origin + Vector3.UP * TORCH_EYE)


## Host: he films (or stops).
func film(on: bool) -> void:
	if on != films:
		_apply_film.rpc(on)


@rpc("authority", "call_local", "reliable")
func _apply_film(on: bool) -> void:
	films = on


## Where the camcorder in his hand points: at one of the others, or slowly from side to side; his head goes with it, and
## his body as far as they do not get round to it.
func _aim_camera(delta: float) -> void:
	_film_clock += delta
	var follow: float = 1.0 - exp(-FILM_FOLLOW * delta)
	var most: float = FILM_TURN_SPEED * delta
	var on_foot: bool = not is_riding and not is_walking_bike
	var may_turn: bool = films and on_foot and not is_taken and not reach.is_finite() and _pace < 0.25
	var yaw: float = 0.0
	var pitch: float = TORCH_PITCH
	var body_yaw: float = 0.0
	if films and on_foot:
		var eye: Vector3 = global_position + Vector3.UP * TORCH_EYE
		var at: Vector3 = _choose_filmed(eye)
		yaw = sin(_film_clock * FILM_SWEEP_RATE) * FILM_SWEEP
		pitch = -0.08
		if at.is_finite():
			var round_: float = wrapf(PathWalker.yaw_of(at - eye) - global_rotation.y, -PI, PI)
			if may_turn:
				# The body is turned from where it is: past his back it goes on round, not all the way back.
				body_yaw = _body_yaw + _beyond(wrapf(round_ - _body_yaw, -PI, PI), FILM_TURN * 0.5)
			var off: float = wrapf(round_ - _body_yaw, -PI, PI)
			if may_turn or absf(off) <= FILM_AHEAD:
				yaw = clampf(off, -FILM_TURN, FILM_TURN)
				pitch = clampf(atan2(at.y - eye.y, maxf(Vector2(at.x - eye.x, at.z - eye.z).length(), 0.1)), -0.6, 0.3)
	if not is_taken:
		_turn_body(body_yaw if may_turn else 0.0, follow, most, may_turn)
	_film_yaw += clampf((yaw - _film_yaw) * follow, -most, most)
	_film_pitch += clampf((pitch - _film_pitch) * follow, -most, most)
	_head.twist = _film_yaw if films and on_foot else lerpf(_head.twist, 0.0, follow)
	_head.pitch = _film_pitch if films and on_foot else lerpf(_head.pitch, 0.0, follow)


## The part of an angle beyond `within`.
static func _beyond(angle: float, within: float) -> float:
	return signf(angle) * maxf(absf(angle) - within, 0.0)


## Turns his body on the spot. Going on, he turns back to his way by the shorter side.
func _turn_body(goal: float, follow: float, most: float, on_spot: bool) -> void:
	if not on_spot:
		_body_yaw = wrapf(_body_yaw, -PI, PI)
	_body_yaw += clampf((goal - _body_yaw) * follow, -most, most) if on_spot else clampf(-_body_yaw * follow * 2.0, -most * 3.0, most * 3.0)
	body.rotation.y = _body_yaw


## The chest of the one he films: the same as before while nobody else is much nearer. INF: nobody.
func _choose_filmed(eye: Vector3) -> Vector3:
	var team: Array[Player] = Graybox.players(get_tree())
	var kept: Vector3 = Vector3.INF
	if is_instance_valid(_filmed) and _filmed in team:
		kept = film_target(eye, [_filmed] as Array[Player])
	var nearest: Player = null
	var nearest_at: float = FILM_REACH
	for player: Player in team:
		var at: Vector3 = film_target(eye, [player] as Array[Player])
		if at.is_finite() and at.distance_to(eye) < nearest_at:
			nearest = player
			nearest_at = at.distance_to(eye)
	if kept.is_finite() and kept.distance_to(eye) <= nearest_at + FILM_KEEP:
		return kept
	_filmed = nearest
	return film_target(eye, [nearest] as Array[Player]) if nearest != null else Vector3.INF


## The chest of the nearest player within FILM_REACH of `eye`, or INF.
static func film_target(eye: Vector3, team: Array[Player]) -> Vector3:
	var best: Vector3 = Vector3.INF
	var best_distance: float = FILM_REACH
	for player: Player in team:
		var chest: Vector3 = player.global_position + Vector3.UP * 1.2
		var distance: float = chest.distance_to(eye)
		if distance < best_distance and distance > 0.5:
			best_distance = distance
			best = chest
	return best


## Host: he stretches his right hand to a point (Vector3.INF lets it fall).
func reach_for(point: Vector3) -> void:
	if point != reach:
		_apply_reach.rpc(point)


@rpc("authority", "call_local", "reliable")
func _apply_reach(point: Vector3) -> void:
	reach = point


## Every peer: from now on a scene moves and poses him, every frame and not every physics tick.
func give_to_scene() -> void:
	is_taken = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	body.position = Vector3.ZERO
	_solid.disabled = true
	_pose.targets = PoseTargets.new()


## Host: what he does while he stands.
func stand_with(clip: StringName) -> void:
	_apply_idle.rpc(clip)


@rpc("authority", "call_local", "reliable")
func _apply_idle(clip: StringName) -> void:
	idle_clip = clip


## Host: gets off and leaves the bike standing at `at`.
func dismount(at: Transform3D) -> void:
	_apply_dismount.rpc(at)


## Host: off the saddle, the bike rolled alongside (or `false`: let go of it).
func walk_bike(on: bool) -> void:
	_apply_walk_bike.rpc(on)


## Host: the tyres of his bike (thorns, then his own repair).
func set_tyres(state: HeroBike.Tyres) -> void:
	if state != tyres:
		_apply_tyres.rpc(state)


@rpc("authority", "call_local", "reliable")
func _apply_tyres(state: HeroBike.Tyres) -> void:
	if state == HeroBike.Tyres.FLAT and tyres == HeroBike.Tyres.WHOLE:
		VehSfx.play_at(self, "tyre_hiss", global_position, 0.0, 1.0, 40.0)
	elif state == HeroBike.Tyres.TAPED:
		VehSfx.play_at(self, "tape_rip", global_position, 0.0, 1.0, 14.0)
	elif state == HeroBike.Tyres.MENDED and tyres != HeroBike.Tyres.WHOLE:
		VehSfx.play_at(self, "pump_stroke", global_position, 0.0, 1.0, 14.0)
	tyres = state
	for bike: HeroBike in [_bike, _walked, get_parent().get_node_or_null(PARKED_NODE) as HeroBike]:
		if bike != null:
			bike.set_tyres(state)


## Host: back on the bike (the parked one is gone).
func mount() -> void:
	_apply_mount.rpc()


@rpc("authority", "call_local", "reliable")
func _apply_dismount(at: Transform3D) -> void:
	is_riding = false
	_bike.visible = false
	_solid.disabled = false
	_drop_parked()
	var parked: HeroBike = HeroBike.spawn(HeroBike.Colour.ARMAN)
	BikeLamp.add_to(parked, false)
	parked.name = PARKED_NODE
	parked.set_tyres(tyres)
	get_parent().add_child(parked)
	parked.global_transform = at


@rpc("authority", "call_local", "reliable")
func _apply_mount() -> void:
	is_riding = true
	_set_walking(false)
	_pose.targets = PoseTargets.new()
	body.position = Vector3.ZERO
	_solid.position = Vector3(0.0, BODY_HEIGHT / 2.0, 0.0)
	_bike.visible = true
	_solid.disabled = true
	_drop_parked()


@rpc("authority", "call_local", "reliable")
func _apply_walk_bike(on: bool) -> void:
	if on:
		is_riding = false
		_bike.visible = false
		_solid.disabled = false
		_solid.position = Vector3(0.0, BODY_HEIGHT / 2.0, 0.0)
		body.position = Vector3.ZERO
		_drop_parked()
	_set_walking(on)


func _set_walking(on: bool) -> void:
	is_walking_bike = on
	_walked.visible = on
	_walked_box.disabled = not on


func _drop_parked() -> void:
	var parked: Node = get_parent().get_node_or_null(PARKED_NODE)
	if parked != null:
		get_parent().remove_child(parked)
		parked.queue_free()


## Brings a newly connected peer up to date.
func send_state(peer_id: int) -> void:
	_teleport.rpc_id(peer_id, transform)
	if films:
		_apply_film.rpc_id(peer_id, true)
	if tyres != HeroBike.Tyres.WHOLE:
		_apply_tyres.rpc_id(peer_id, tyres)
	if is_walking_bike:
		_apply_walk_bike.rpc_id(peer_id, true)
	var parked: Node3D = get_parent().get_node_or_null(PARKED_NODE) as Node3D
	if not is_riding and parked != null:
		_apply_dismount.rpc_id(peer_id, parked.global_transform)
