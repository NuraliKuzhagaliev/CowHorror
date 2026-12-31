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
## Talking he looks at whoever is nearest within this reach (metres), as far round as his neck goes (radians).
const TALKS_TO: float = 9.0
const NECK: float = 0.9
## He stays on the one he films until another is nearer by this much (metres).
const FILM_KEEP: float = 1.5
## `film_whom`: nobody, he films what lies before him.
const FILMS_THE_WAY: int = -1
## Seconds for his arms to come up to the camcorder, the bars or a door, and to come down.
const ARM_SECONDS: float = 0.35
## Riding or walking his bike he has both hands on the bars: the camcorder stands on the rear rack of his bike, its lens back at those who ride behind him.
const CAMERA_KIND: StringName = &"camcorder"
const REAR_MOUNT: Transform3D = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.06), Vector3(0.0, 0.81, 0.58))

## His feet and his wheels are always on the ground that is there now, whatever his path says (a bridge that comes down, a
## bike that stood on the way when the path was laid): looked for this far above and below the last height (metres).
## With none so near it is looked for FLOOR_FALL below; over a gap he keeps to the path. He follows it this quickly (1/s).
const FLOOR_UP: float = 0.7
const FLOOR_DOWN: float = 1.3
const FLOOR_FOLLOW: float = 25.0
const FLOOR_FALL: float = 4.0
## Half the distance of his wheels: riding he leans with the slope between them.
const WHEEL_HALF: float = 0.55
## He turns no faster than this at the corners of his path (radians a second).
const TURN_RATE: float = 5.0
## Riding past somebody on his line he keeps this far aside, looks for them this far ahead and behind, and moves over at
## this speed (metres, metres, m/s).
const PASS_SIDE: float = 1.1
const PASS_REACH: float = 5.0
const PASS_SPEED: float = 1.4
## He only moves over where there is ground beside his line (not off the edge of a bridge), this near to its height (metres).
const PASS_GROUND: float = 1.2
## Riding beside somebody he keeps this far from them, and no further than this from the middle of his way (metres): the
## path by the river is three metres wide, further out his wheels are in the grass. He looks for room there so often
## (ticks), and weaves a little all the while: so far (metres), so quickly (radians a second).
const BESIDE: float = 1.0
const BESIDE_MOST: float = 1.0
const NARROW: float = 0.3
const BESIDE_EVERY: int = 6
const SWAY: float = 0.08
const SWAY_RATE: float = 1.7
## In the saddle his head turns so far to a sound (radians): over his shoulder.
const HEED_MOST: float = 1.45
## His bike leans into a move to the side by this much for each m/s of it (radians).
const SIDE_LEAN: float = 0.09
## Two rings of his bell: the second so long after the first (seconds). His bell is a little lower than theirs.
const RING_APART: float = 0.32
const RING_PITCH: float = 0.93
const RING_REACH: float = 140.0
## His mouth opens and shuts so quickly over his words when he is frightened (radians a second).
const SHOUT_RATE: float = 17.0
## On foot he reaches the bell of his parked bike from this near (metres).
const BELL_NEAR: float = 4.0

var body: ArmanNpc
## What he does while his line is typed (`SpeakingBodies`), or null.
var speech: SpeechGesture
var is_riding: bool = true
## On foot, rolling his bike by the handlebar.
var is_walking_bike: bool = false

## A scene moves and poses him now (TreeLoss): he no longer follows his path, his pace or the players around him.
var is_taken: bool = false
## A scene that has him turns his head so (radians: round, up); INF: it does not.
var scene_head: Vector2 = Vector2.INF
## The face a scene gives him while it has him (`give_to_scene`), and for how long he goes on being frightened by himself (seconds).
var scene_face: ArmanNpc.Face = ArmanNpc.Face.CALM
var frightened_for: float = 0.0
var _fear_clock: float = 0.0
## What his mug hangs from while no bike of his is near his hands (his wrist, on the bridge); null: his handlebar.
var mug_hook: Node3D
## What he does while he stands (a clip of `ArmanNpc`).
var idle_clip: StringName = &"idle"

## Where his right hand goes (a door's handle), in the world; INF: nowhere. Or his left one, when the right holds something.
var reach: Vector3 = Vector3.INF
var reach_side: int = PoseTargets.RIGHT
## He films with the camcorder in his hand (every peer turns it the same way from what it sees).
var films: bool = false
## Whom he has to film (a peer), FILMS_THE_WAY, or 0: whoever is nearest.
var filmed_peer: int = 0
## How the tyres of his bike are, ridden, walked or parked.
var tyres: HeroBike.Tyres = HeroBike.Tyres.WHOLE
## The camcorder he films with (`carry_camera`): in his right hand on foot, on the rear rack while he rides.
var camcorder: Node3D

var _walked: HeroBike
var _walked_box: CollisionShape3D
var _pose: InteractionPose
var _skeleton: Skeleton3D

## The seconds of the step along the path that is being made; 0: he is being placed.
var _step: float = 0.0
var _aside: float = 0.0
## Host: a game steers him (MugGame): so far to the right of his line, and this quickly there (m/s). NAN: he steers himself.
var steers_to: float = NAN
var steer_speed: float = PASS_SPEED
## In the saddle he turns his head to a sound there (the world); INF: he looks where he rides.
var heeds: Vector3 = Vector3.INF
## Host: whom he rides beside; null: he keeps to the middle of his way. Then where he wants to be there, as looked for last.
var companion: Player
var _beside: float = 0.0
var _beside_ticks: int = 0
## Host: there is no room beside his companion now: he drops behind their shoulder.
var has_no_room: bool = false
var _sway_clock: float = 0.0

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
## Where the camcorder has his head, and what his talk adds: how far round to whom he talks to, and all of it.
var _head_at: Vector2 = Vector2.ZERO
var _to_them: float = 0.0
var _said: Vector2 = Vector2.ZERO
var _gait: NpcGait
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
	_gait = NpcGait.add_to(body, _skeleton, _pose)
	_gait.solid = solid
	# The head goes after the camcorder (a modifier after the arms').
	_head = HeadLook.new()
	_head.name = "HeadLook"
	_head.flip_pitch = true
	_skeleton.add_child(_head)
	_last = global_position


func _physics_process(delta: float) -> void:
	if not is_taken:
		super(delta)


func advance(delta: float) -> void:
	_step = delta
	super(delta)
	_step = 0.0


## Along the path, but on the ground, round the riders on his line, and without a jerk at its corners.
func _place_on_path() -> void:
	var was: Vector3 = position
	var turned: Vector3 = rotation
	super()
	if not is_inside_tree():
		return
	var is_step: bool = _step > 0.0
	var before: float = _aside
	_aside = move_toward(_aside, _side_now(), (PASS_SPEED if is_nan(steers_to) else steer_speed) * _step) if is_step else 0.0
	var ahead: Vector3 = PathWalker.heading_at(path, distance)
	position += ahead.cross(Vector3.UP) * _aside
	var on_path: float = position.y
	var from: Vector3 = Vector3(position.x, was.y if is_step else on_path, position.z)
	var floor_y: float = floor_height(get_world_3d(), from, FLOOR_UP, FLOOR_DOWN)
	if is_nan(floor_y):
		# Nothing right under him: something further down that he has to come down to, or a gap he goes over as his path
		# does. Never up: from a place that has sunk he does not rise back to where the path was laid.
		floor_y = floor_height(get_world_3d(), from, 0.0, FLOOR_FALL)
		if is_nan(floor_y):
			floor_y = minf(was.y, on_path) if is_step else on_path
	position.y = lerpf(was.y, floor_y, 1.0 - exp(-FLOOR_FOLLOW * _step)) if is_step else floor_y
	var pitch: float = _slope(ahead) if is_riding else 0.0
	if is_step:
		rotation.x = lerpf(turned.x, pitch, 1.0 - exp(-10.0 * _step))
		# He steers to where he goes, and leans into it.
		var sideways: float = (_aside - before) / _step
		var yaw: float = rotation.y - (atan2(sideways, maxf(speed, 1.0)) if is_riding else 0.0)
		rotation.y = rotate_toward(turned.y, yaw, TURN_RATE * _step)
		rotation.z = lerpf(turned.z, sideways * SIDE_LEAN if is_riding else 0.0, 1.0 - exp(-6.0 * _step))
	else:
		rotation.x = pitch
		rotation.z = 0.0


## How his bike stands on the slope under its wheels (radians, + nose up).
func _slope(ahead: Vector3) -> float:
	var front: float = floor_height(get_world_3d(), position + ahead * WHEEL_HALF, 0.4, 0.4)
	var back: float = floor_height(get_world_3d(), position - ahead * WHEEL_HALF, 0.4, 0.4)
	return 0.0 if is_nan(front) or is_nan(back) else atan2(front - back, WHEEL_HALF * 2.0)


## Host: how far to his right of his line he rides now: round somebody who is on it, or beside his companion.
func _side_now() -> float:
	if not is_riding:
		return 0.0
	if not is_nan(steers_to):
		return steers_to if _has_ground_aside(steers_to) else 0.0
	if not is_instance_valid(companion) or companion.is_dead:
		companion = null
		has_no_room = false
		return _side_to_pass()
	_sway_clock += _step
	_beside_ticks -= 1
	if _beside_ticks <= 0:
		_beside_ticks = BESIDE_EVERY
		_beside = _side_beside()
	return _beside + sin(_sway_clock * SWAY_RATE) * SWAY * clampf(speed / 3.0, 0.0, 1.0)


## Beside his companion on the side he is on already, on the other one where there is no room. Somebody else on the way there
## is ridden round first.
func _side_beside() -> float:
	var right: Vector3 = PathWalker.heading_at(path, distance).cross(Vector3.UP)
	var theirs: float = (companion.global_position - PathWalker.point_at(path, distance)).dot(right)
	var side: float = beside_of(theirs, _aside)
	for player: Player in Graybox.players(get_tree()):
		var off: Vector3 = player.global_position - global_position
		if player != companion and Vector2(off.x, off.z).length() < PASS_SIDE * 1.5:
			return _side_to_pass()
	has_no_room = _is_walled(right * (side - _aside)) or not _has_ground_aside(side)
	return _side_to_pass() if has_no_room else side


## Where he rides beside somebody who is `theirs` metres to the right of his line while he is `his`: on the side he is on, as
## long as there is room for him there. A little less room (NARROW) does not send him across their line and back.
static func beside_of(theirs: float, his: float, apart: float = BESIDE) -> float:
	var side: float = signf(his - theirs) if absf(his - theirs) > 0.2 else (-1.0 if theirs > 0.0 else 1.0)
	if absf(theirs + side * apart) > BESIDE_MOST + NARROW and absf(theirs - side * apart) < absf(theirs + side * apart):
		side = -side
	return clampf(theirs + side * apart, -BESIDE_MOST, BESIDE_MOST)


## How far to the right of his line he is (metres).
func aside() -> float:
	return _aside


## Every peer: how fast he is seen to go (m/s).
func pace() -> float:
	return _pace


## Every peer: the bike of his that is there now, ridden, walked or parked; null with none.
func shown_bike() -> HeroBike:
	if is_riding:
		return _bike
	return _walked if is_walking_bike else get_parent().get_node_or_null(PARKED_NODE) as HeroBike


## Host: in the saddle he turns his head to a sound there (INF: back to the road).
func heed(point: Vector3) -> void:
	if point != heeds:
		_apply_heed.rpc(point)


@rpc("authority", "call_local", "reliable")
func _apply_heed(point: Vector3) -> void:
	heeds = point


## Host: he has yet to get across the line of his companion: a little ahead of them there is room for it.
func is_crossing_over() -> bool:
	if not is_instance_valid(companion):
		return false
	return absf(_beside - _aside) > BESIDE


## Host: how far to his right he rides now so as not to go through a player who is on his line.
func _side_to_pass() -> float:
	var ahead: Vector3 = PathWalker.heading_at(path, distance)
	var right: Vector3 = ahead.cross(Vector3.UP)
	var line: Vector3 = PathWalker.point_at(path, distance)
	var best: float = PASS_REACH
	var side: float = 0.0
	for player: Player in Graybox.players(get_tree()):
		var to: Vector3 = player.global_position - line
		var off: float = to.dot(right)
		var along: float = absf(to.dot(ahead))
		if along < best and absf(off) < PASS_SIDE and absf(to.y) < BODY_HEIGHT:
			best = along
			# On the side he is on already, else on the freer one.
			var way: float = signf(_aside) if absf(_aside) > 0.2 else (-1.0 if off > 0.0 else 1.0)
			side = off + way * PASS_SIDE
	side = clampf(side, -PASS_SIDE, PASS_SIDE)
	return side if side != 0.0 and not _is_walled(right * side) and _has_ground_aside(side) else 0.0


## Whether the ground goes on `side` metres to his right for as long as he needs to come back to his line.
func _has_ground_aside(side: float) -> bool:
	var reach_back: float = speed * maxf(absf(side), absf(_aside)) / PASS_SPEED + WHEEL_HALF * 2.0
	var steps: int = ceili(reach_back)
	for index: int in steps + 1:
		var along: float = distance + reach_back * index / steps
		var right: Vector3 = PathWalker.heading_at(path, along).cross(Vector3.UP)
		# A little further out than his wheels: the edge itself is no place to ride.
		var at: Vector3 = PathWalker.point_at(path, along) + right * (side + signf(side) * BODY_RADIUS)
		if is_nan(floor_height(get_world_3d(), at, PASS_GROUND, PASS_GROUND)):
			return false
	return true


## The height of the ground under `at` (world), from `up` metres above it to `down` below it; NAN with none there.
## Vehicles, people and doors are no ground.
static func floor_height(world: World3D, at: Vector3, up: float, down: float) -> float:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * up, at + Vector3.DOWN * down, 1)
	var skip: Array[RID] = []
	for attempt: int in 6:
		query.exclude = skip
		var hit: Dictionary = world.direct_space_state.intersect_ray(query)
		if hit.is_empty():
			return NAN
		var solid: Node = hit["collider"] as Node
		if solid is CharacterBody3D or solid.get_parent() is RoadFriend or solid.get_parent() is Door:
			skip.append(hit["rid"] as RID)
			continue
		return (hit["position"] as Vector3).y
	return NAN


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	_gait.on_foot = not is_riding and not is_taken and (_pace > 0.25 or idle_clip == &"idle")
	_gait.swings_arms = body.current_clip() != ArmanNpc.CLIP_PANIC
	_show_fear(delta)
	# Even while a scene poses him the camcorder in his hand keeps turning to the others.
	_talk(delta)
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
		# One hand may point at something meanwhile.
		_pose_reach(delta, targets)
		_pose.targets = targets
		return
	_pose_reach(delta, targets)
	_push_weight = move_toward(_push_weight, 1.0 if is_walking_bike else 0.0, delta / ARM_SECONDS)
	if is_walking_bike:
		InteractionDriver.hold_handlebar(_pose.rig, _skeleton, _walked, WALKED_SIDE, smoothstep(0.0, 1.0, _push_weight), targets)
	else:
		# Rolling a bike he is not stepped aside: the bike and his hands stay together.
		_step_around()
		if speech != null and body.current_clip() != &"talk":
			var is_full: bool = _pose.hands != null and _pose.hands.is_busy(RigMeasure.RIGHT)
			speech.pose_arms(_pose.rig, targets, [_pose.hands == null or not _pose.hands.is_busy(RigMeasure.LEFT), not is_full and _reach_weight <= 0.0] as Array[bool])
	_pose.targets = targets
	var clip: StringName = idle_clip
	if _pace > RUN_FROM:
		# On foot he only ever runs from something.
		clip = ArmanNpc.CLIP_PANIC
	elif _pace > 0.25:
		clip = &"walk"
	if body.current_clip() != clip and (clip != idle_clip or body.current_clip() != &"talk"):
		body.play(clip)


## Every peer: something has frightened him; it is in his face for so long.
func frighten(seconds: float) -> void:
	frightened_for = maxf(frightened_for, seconds)


## A frightened one shouts what he says.
func _show_fear(delta: float) -> void:
	frightened_for = maxf(frightened_for - delta, 0.0)
	_fear_clock += delta
	if is_taken:
		body.face = scene_face
	elif frightened_for <= 0.0:
		body.face = ArmanNpc.Face.CALM
	else:
		body.face = ArmanNpc.Face.SHOUTS if speech != null and sin(_fear_clock * SHOUT_RATE) > 0.0 else ArmanNpc.Face.AFRAID


## The words move his head: he turns it to whoever is near, nods and tilts it.
func _talk(delta: float) -> void:
	var is_filming: bool = films and not is_riding and not is_walking_bike
	_to_them = lerpf(_to_them, _round_to_nearest() if speech != null and not is_filming else 0.0, 1.0 - exp(-FILM_FOLLOW * delta))
	_said = Vector2(_to_them, 0.0)
	if speech == null:
		return
	speech.advance(delta, not is_riding and not is_walking_bike and _pace < RUN_FROM)
	if speech.is_over():
		speech = null
		return
	_said += speech.head()


## How far round the nearest of them stands (radians); 0 when nobody is near or they are behind his back.
func _round_to_nearest() -> float:
	var nearest: float = TALKS_TO
	var round_: float = 0.0
	for player: Player in Graybox.players(get_tree()):
		var to: Vector3 = player.global_position - global_position
		if to.length() < nearest:
			nearest = to.length()
			round_ = wrapf(PathWalker.yaw_of(to) - global_rotation.y - _body_yaw, -PI, PI)
	return clampf(round_, -NECK, NECK) if absf(round_) < PI * 0.75 else 0.0


## His hand on its way to `reach`, there, or on its way back.
func _pose_reach(delta: float, targets: PoseTargets) -> void:
	if reach.is_finite():
		_reach_last = reach
	_reach_weight = move_toward(_reach_weight, 1.0 if reach.is_finite() else 0.0, delta / ARM_SECONDS)
	if _reach_weight <= 0.0:
		return
	targets.hand_weight[reach_side] = 0.0
	targets.arm_weight[reach_side] = smoothstep(0.0, 1.0, _reach_weight)
	targets.arm_target[reach_side] = _pose.rig.world_to_canon(_skeleton) * _reach_last
	targets.arm_in_spine[reach_side] = false
	if reach_side == PoseTargets.LEFT and not is_riding:
		# What he holds out lies on the open palm, the fingers towards whoever is to take it.
		targets.hand_weight[reach_side] = 1.0
		targets.hand_normal[reach_side] = Vector3.UP
		targets.hand_thumb[reach_side] = Vector3.LEFT
		targets.hand_shape[reach_side] = HandRig.cupped()


## Every peer: where the palm of his left hand is, as it was drawn last (the bones themselves are back in the animation's
## pose between two frames); INF before he is built.
func left_palm() -> Vector3:
	if _skeleton == null:
		return Vector3.INF
	return RigMeasure.shown(_skeleton) * _pose.rig.to_skeleton(_pose.hand_position[RigMeasure.LEFT])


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
	hands.torch_hand = RigMeasure.RIGHT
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


## Host: he films this player and nobody else (0: the nearest again; FILMS_THE_WAY: nobody).
func film_whom(peer: int) -> void:
	if peer != filmed_peer:
		_apply_filmed.rpc(peer)


@rpc("authority", "call_local", "reliable")
func _apply_filmed(peer: int) -> void:
	filmed_peer = peer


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
	var heeded: float = 0.0
	if is_riding and heeds.is_finite():
		heeded = clampf(wrapf(PathWalker.yaw_of(heeds - global_position) - global_rotation.y, -PI, PI), -HEED_MOST, HEED_MOST)
	_head_at = Vector2(_film_yaw, _film_pitch) if films and on_foot else _head_at.lerp(Vector2(heeded, 0.0), follow)
	_head.twist = _head_at.x + _said.x
	_head.pitch = _head_at.y + _said.y
	if is_taken and scene_head.is_finite():
		_head.twist = scene_head.x + _said.x
		_head.pitch = scene_head.y + _said.y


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
	if filmed_peer == FILMS_THE_WAY:
		return Vector3.INF
	var team: Array[Player] = Graybox.players(get_tree())
	if filmed_peer != 0:
		var chosen: Array[Player] = team.filter(func(player: Player) -> bool: return player.get_multiplayer_authority() == filmed_peer)
		if not chosen.is_empty():
			return film_target(eye, chosen)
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


## Whether he can ring: from the saddle, with his bike in his hands or standing by it.
func has_bell() -> bool:
	return is_riding or is_walking_bike or parked_at().distance_to(global_position) < BELL_NEAR


## Host: "I'm here", two rings from where he is.
func ring_bell() -> void:
	_apply_bell.rpc()


@rpc("authority", "call_local", "reliable")
func _apply_bell() -> void:
	_blow()
	get_tree().create_timer(RING_APART, false).timeout.connect(_blow)


func _blow() -> void:
	var at: Vector3 = (global_position if is_riding or is_walking_bike else parked_at()) + Vector3.UP
	var speaker: AudioStreamPlayer3D = AiSfx.play_at(self, BikeBell.ONE_BLOW, at, 2.0, RING_REACH)
	if speaker != null:
		speaker.pitch_scale *= RING_PITCH


## Host: he stretches his right hand (or the left one) to a point (Vector3.INF lets it fall).
func reach_for(point: Vector3, with_left: bool = false) -> void:
	if point != reach:
		_apply_reach.rpc(point, with_left)


@rpc("authority", "call_local", "reliable")
func _apply_reach(point: Vector3, with_left: bool) -> void:
	reach = point
	if point.is_finite():
		reach_side = PoseTargets.LEFT if with_left else PoseTargets.RIGHT


## The lamp of the bike he rides.
func lamp() -> BikeLamp:
	return _bike.find_child(String(BikeLamp.NODE_NAME), true, false) as BikeLamp


## Every peer: from now on a scene moves and poses him, every frame and not every physics tick.
func give_to_scene() -> void:
	is_taken = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	body.position = Vector3.ZERO
	_solid.disabled = true
	_pose.targets = PoseTargets.new()


## Every peer: a scene poses his limbs so this frame, and has put his root where it is (`give_to_scene`).
func pose_as(targets: PoseTargets) -> void:
	_pose.targets = targets


## His measures and his bones, for a scene that poses him.
func rig() -> RigMeasure:
	return _pose.rig


func skeleton() -> Skeleton3D:
	return _skeleton


## Every peer: the scene is over, he stands on his own feet where it left him.
func take_back() -> void:
	is_taken = false
	scene_head = Vector2.INF
	scene_face = ArmanNpc.Face.CALM
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	rotation = Vector3(0.0, rotation.y, 0.0)
	_target = transform
	_last = global_position
	_pace = 0.0
	_push_weight = 0.0
	_solid.disabled = is_riding
	_pose.targets = PoseTargets.new()
	body.play(idle_clip)
	reset_physics_interpolation()


## Every peer, for a scene: his bike has left his hands and is there now.
func let_go_of_bike(at: Transform3D) -> void:
	_apply_dismount(at)
	_set_walking(false)
	var lamp_: BikeLamp = parked_bike().find_child(String(BikeLamp.NODE_NAME), true, false) as BikeLamp
	if lamp_ != null:
		lamp_.set_lit(true)


## Every peer: the bike that stands or lies about without him, or null.
func parked_bike() -> HeroBike:
	return get_parent().get_node_or_null(PARKED_NODE) as HeroBike


## Host: what he does while he stands.
func stand_with(clip: StringName) -> void:
	_apply_idle.rpc(clip)


@rpc("authority", "call_local", "reliable")
func _apply_idle(clip: StringName) -> void:
	idle_clip = clip
	# The talking of a clip like this one has no end of its own.
	if body.current_clip() == &"talk":
		body.play(clip)


## Every peer, as the level is made: he is on foot, his bike parked at `at` and he `aside` metres to the left of it, turned
## to `facing`.
func stand_beside(at: Transform3D, aside: float, facing: Vector3) -> void:
	_apply_dismount(at)
	position = at * Vector3(-aside, 0.0, 0.0)
	rotation = Vector3(0.0, PathWalker.yaw_of(facing - position), 0.0)
	_target = transform
	_last = global_position


## Where his parked bike stands (the world); where he is with none.
func parked_at() -> Vector3:
	var parked: Node3D = get_parent().get_node_or_null(PARKED_NODE) as Node3D
	return parked.global_position if parked != null else global_position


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
	_apply_idle.rpc_id(peer_id, idle_clip)
	if reach.is_finite():
		_apply_reach.rpc_id(peer_id, reach, reach_side == PoseTargets.LEFT)
	if films:
		_apply_film.rpc_id(peer_id, true)
		_apply_filmed.rpc_id(peer_id, filmed_peer)
	if tyres != HeroBike.Tyres.WHOLE:
		_apply_tyres.rpc_id(peer_id, tyres)
	if is_walking_bike:
		_apply_walk_bike.rpc_id(peer_id, true)
	var parked: Node3D = get_parent().get_node_or_null(PARKED_NODE) as Node3D
	if is_riding:
		_apply_mount.rpc_id(peer_id)
	elif parked != null:
		_apply_dismount.rpc_id(peer_id, parked.global_transform)
