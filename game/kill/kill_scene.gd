class_name KillScene
extends Node3D
## One kill, played on one peer (docs/KILL_SCENE.md). Every peer makes its own `KillScene` from the same `KillEvent` and
## runs it on its own clock, so everybody sees the same stages at the same moments with nothing else sent: the victim's
## real body is hidden and a copy of it (`KillBody`) is held out, turned, torn and eaten here; her side of it (the long
## grabbing legs, her neck and jaw) is a `KillCowPose` on her model that this scene points every frame. The victim's peer
## also gets the kill camera. The remains (the arm, then the corpse) are
## added to the level's `KillRemains` at their moments; the host's copy of those is the one that is simulated.
##
## Stages (`KillTimeline.Stage`) change only through `_set_stage`, in order, each entered once; named moments fire once
## when the clock passes them. The scene can end early (`end_early`): a rescue before the arm is torn off lets the victim
## go, a cancel (the victim left the game) just stops, a commit (anything after the arm) drops the body dead at once.

signal stage_changed(stage: KillTimeline.Stage)
signal moment_reached(moment: StringName)
## The scene is over on this peer (after the victim's death is in, on the victim's peer).
signal finished(scene: KillScene)

enum Ending { NONE, COMPLETE, RESCUED, CANCELLED, COMMITTED }

## The body is held this far in front of her (metres, flat, from her centre): out at the end of her grown legs, clear of
## her head. A body caught closer is pushed out to `GRAB_MIN`.
const GRAB_MIN: float = 2.35
const GRAB_MAX: float = 2.7
## Her grabbing legs grow to this many times their length while she holds the body.
const LEG_STRETCH: float = 1.3
## Feet above the floor while she holds the body up.
const LIFT_CATCH: float = 0.15
const LIFT_ARM: float = 0.25
const LIFT_STAB: float = 0.45
## For the bite the legs pull the body in to this far from her and this high, and her neck reaches out for its head.
const BITE_DISTANCE: float = 1.95
const LIFT_BITE: float = 0.2
## Her snout comes down on the head this steeply (rise per metre forward, negative = from above).
const BITE_SLOPE: float = -0.45
## Her mouth at rest (before her pose is known): this far in front of her and this high.
const MOUTH_FORWARD: float = 1.05
const MOUTH_HEIGHT: float = 1.35
## The body lands a little further out than where she bit it.
const LAND_BACK: float = 0.15
## The victim's peer waits this long for the host's word that the victim is dead before giving the camera back.
const DEATH_WAIT: float = 2.5
## The arm flies off at about this speed (m/s).
const ARM_THROW: float = 4.2

var event: KillEvent
var timeline: KillTimeline
var time: float = 0.0
var stage: KillTimeline.Stage = KillTimeline.Stage.CATCH
var ending: Ending = Ending.NONE
var victim: Player
var cow: Zorka
var remains: KillRemains
var body: KillBody
var camera: KillCamera

var _moments: Array[Array] = []
var _next_moment: int = 0
var _cow_pose: KillCowPose
## Which of her grabbing legs tears the arm (and later stabs), and each leg's outward side (world).
var _rip_leg: int = 0
var _leg_out: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT]
## Where the victim's head was when she bit it off.
var _bitten_at: Vector3 = Vector3.ZERO
## From her to the victim, flat; the victim's yaw that faces her; the floor where the body lands.
var _away: Vector3 = Vector3.BACK
var _face_yaw: float = 0.0
var _grab: Vector3 = Vector3.ZERO
var _bite_feet: Vector3 = Vector3.ZERO
var _land: Vector3 = Vector3.ZERO
var _camera_side: float = 1.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _waiting: bool = false
var _wait_left: float = 0.0
var _quiet: bool = false
var _held: bool = false
var _was_locked: bool = false
var _hidden_huds: Dictionary[int, bool] = {}
var _ripped_at: float = -1.0


## Sets up and starts playing, `skip` seconds in (a client that heard of it late). `victim`/`cow` may be null.
func start(kill: KillEvent, who: Player, by: Zorka, store: KillRemains, skip: float = 0.0) -> void:
	event = kill
	victim = who
	cow = by
	remains = store
	timeline = kill.timeline()
	_moments = timeline.moments()
	_rng.seed = kill.seed_value
	_camera_side = 1.0 if kill.arm_side == 0 else -1.0
	_plan_geometry()
	body = KillBody.create(kill.character)
	add_child(body)
	body.global_position = kill.victim_at
	body.rotation.y = kill.victim_yaw
	if body.pose != null:
		body.pose.pull_side = kill.arm_side
		body.pose.phase = float(posmod(kill.seed_value, 628)) * 0.01
	_hold_victim()
	if is_victim_peer():
		camera = KillCamera.new()
		camera.name = "KillCamera"
		add_child(camera)
	_take_cow()
	_set_stage(KillTimeline.Stage.CATCH, true)
	time = clampf(skip, 0.0, 0.5)
	_pose_now()
	if camera != null:
		camera.begin(victim.get_node(^"%Camera") as Camera3D if victim != null else null)


func is_victim_peer() -> bool:
	return victim != null and is_instance_valid(victim) and victim.is_multiplayer_authority()


func is_over() -> bool:
	return ending != Ending.NONE


## The whole set of moments that have fired (tests and the capture tool read it).
func moments_done() -> int:
	return _next_moment


func _process(delta: float) -> void:
	if _waiting:
		_wait_for_death(delta)
		return
	if is_over() or timeline == null:
		return
	if victim != null and not is_instance_valid(victim):
		# The victim left the game (their body is gone everywhere): the scene stops here.
		victim = null
		end_early(Ending.CANCELLED)
		return
	time += delta
	_advance()
	if is_over():
		return
	_pose_now()
	if time >= timeline.total():
		_complete()


# ---- the machine ----------------------------------------------------------------------------------------------

func _advance() -> void:
	var due: KillTimeline.Stage = timeline.stage_at(time)
	while int(stage) < int(due):
		var next: int = int(stage) + 1
		while next < int(due) and timeline.length_of(next as KillTimeline.Stage) <= 0.0:
			next += 1
		_set_stage(next as KillTimeline.Stage)
	while _next_moment < _moments.size() and time >= float(_moments[_next_moment][0]):
		var moment: StringName = _moments[_next_moment][1]
		_next_moment += 1
		_on_moment(moment)
		moment_reached.emit(moment)


func _set_stage(next: KillTimeline.Stage, first: bool = false) -> void:
	if not first and next == stage:
		return
	stage = next
	_enter(next)
	stage_changed.emit(next)


func _enter(next: KillTimeline.Stage) -> void:
	# The rest of what each stage does happens at its moments (`_on_moment`) and in the pose (`_pose_now`).
	match next:
		KillTimeline.Stage.DONE:
			if body != null:
				body.freeze_clip()


func _on_moment(moment: StringName) -> void:
	match moment:
		KillTimeline.MOMENT_GRAB:
			_loud(func() -> void:
				CowSfx.play_roar(_mouth_point(), -3.0)
				CowSfx.play_kill_hit(body.chest(), -10.0)
				Sfx.play_at(self, "hurt", body.chest(), 2.0, 1.05, 30.0)
				Vfx.flash(self, body.chest(), Color(0.7, 0.08, 0.05), 1.2, 4.0, 0.12)
				_shake(0.5))
		KillTimeline.MOMENT_WRENCH:
			_loud(func() -> void:
				CowSfx.play_kill_hit(body.chest(), -9.0)
				_shake(0.35))
		KillTimeline.MOMENT_RIP:
			_rip_arm()
		KillTimeline.MOMENT_STAB:
			_loud(func() -> void:
				var belly: Vector3 = body.belly()
				KillVfx.splash(_fx_parent(), belly, -_toward_cow() + Vector3.UP * 0.4, event.seed_value + 2, 28, 3.2, _land.y)
				KillVfx.splash(_fx_parent(), belly, _toward_cow() + Vector3.UP * 0.2, event.seed_value + 3, 12, 2.0, _land.y)
				CowSfx.play_kill_hit(belly, 0.0)
				Sfx.play_at(self, "hurt", body.chest(), 4.0, 0.92, 30.0)
				_shake(0.85))
		KillTimeline.MOMENT_BITE:
			_bite_head()
		KillTimeline.MOMENT_LAND:
			_lay_corpse()


## Runs an effect unless the scene is skipping ahead (a commit jumps over moments without their noise).
func _loud(effect: Callable) -> void:
	if not _quiet and body != null:
		effect.call()


func _rip_arm() -> void:
	if body == null:
		return
	var side: int = event.arm_side
	var part: StringName = KillPose.arm_part(side)
	if not body.has_part(part):
		return
	var shoulder: Vector3 = body.part_position(part)
	var at: Transform3D = KillRemains.arm_transform_from(body, side)
	var outward: Vector3 = _right() * (1.0 if side == 0 else -1.0)
	# Flung up and over toward her flank by the claw that tore it (not out at the camera, which watches from that side).
	var throw: Vector3 = (_toward_cow() * 0.55 + outward * 0.3 + Vector3.UP * 1.0).normalized() * ARM_THROW * _rng.randf_range(0.85, 1.15)
	var spin: Vector3 = Vector3(_rng.randf_range(-6.0, 6.0), _rng.randf_range(-4.0, 4.0), _rng.randf_range(-6.0, 6.0))
	body.remove_part(part)
	_ripped_at = time
	if remains != null:
		remains.add_arm(event.id + "_arm", event.character, side, at, throw, spin)
	_loud(func() -> void:
		KillVfx.splash(_fx_parent(), shoulder, outward + Vector3.UP * 0.5, event.seed_value + 1, 26, 3.4, _land.y)
		var stump: Node3D = body.skeleton.get_node_or_null(NodePath("Stump_" + str(part))) as Node3D if body.skeleton != null else null
		if stump != null and stump.get_child_count() > 0:
			var cap: Node3D = stump.get_child(0) as Node3D
			KillVfx.jet(_fx_parent(), cap, cap.position, event.seed_value + 11, 1.4, 26.0, 2.2, _land.y)
		CowSfx.play_kill_hit(shoulder, 0.0)
		Sfx.play_at(self, "hurt", body.chest(), 5.0, 1.12, 30.0)
		_shake(0.8))


func _bite_head() -> void:
	if body == null or not body.has_part(KillPose.HEAD):
		return
	var neck: Vector3 = body.part_position(KillPose.HEAD)
	_bitten_at = _head_point()
	body.remove_part(KillPose.HEAD)
	_loud(func() -> void:
		KillVfx.splash(_fx_parent(), neck, Vector3.UP + _away * 0.3, event.seed_value + 4, 34, 3.0, _land.y)
		var stump: Node3D = body.skeleton.get_node_or_null(NodePath("Stump_" + str(KillPose.HEAD))) as Node3D if body.skeleton != null else null
		if stump != null and stump.get_child_count() > 0:
			var cap: Node3D = stump.get_child(0) as Node3D
			KillVfx.jet(_fx_parent(), cap, cap.position, event.seed_value + 12, 2.2, 34.0, 2.8, _land.y)
		CowSfx.play_kill_hit(neck, 2.0)
		_shake(1.0))


## The falling copy becomes the corpse entry (built from the same numbers on every peer and after a reload).
func _lay_corpse() -> void:
	if body == null:
		return
	_loud(func() -> void:
		Sfx.play_at(self, "hit_wood", _land, 2.0, 0.45, 25.0)
		KillVfx.splash(_fx_parent(), _land + Vector3.UP * 0.2, Vector3.UP, event.seed_value + 5, 10, 1.4, _land.y)
		_shake(0.3))
	if remains != null:
		remains.add_corpse(event.id + "_body", event.character, event.arm_side, corpse_transform())
	body.queue_free()
	body = null


## Where the corpse lies: on the floor where the body lands, its feet towards her.
func corpse_transform() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, _face_yaw), _land)


# ---- posing every frame -------------------------------------------------------------------------------------------

func _pose_now() -> void:
	var feet: Vector3 = event.victim_at
	var yaw: float = _face_yaw
	var lying: float = 0.0
	var pull: float = 0.0
	var curl: float = 0.0
	var arch: float = 0.0
	var flail: float = 0.0
	var t: float = timeline.into(stage, time)
	var p: float = timeline.progress(stage, time)
	var lift_arm: Vector3 = _grab + Vector3.UP * LIFT_ARM
	var stab_end: Vector3 = _grab + Vector3.UP * LIFT_STAB
	match stage:
		KillTimeline.Stage.CATCH:
			var k: float = _ease_out(p)
			feet = event.victim_at.lerp(_grab, k) + Vector3.UP * LIFT_CATCH * k
			yaw = event.victim_yaw if timeline.turn_seconds > 0.0 else lerp_angle(event.victim_yaw, _face_yaw, k)
			flail = 0.6 * k
			curl = 0.1
		KillTimeline.Stage.TURN:
			feet = _grab + Vector3.UP * LIFT_CATCH
			yaw = lerp_angle(event.victim_yaw, _face_yaw, _smooth(p))
			flail = 0.85
			curl = 0.1
		KillTimeline.Stage.ARM_RIP:
			feet = (_grab + Vector3.UP * LIFT_CATCH).lerp(lift_arm, p)
			if t < KillTimeline.RIP_AT:
				pull = _smooth(t / KillTimeline.RIP_AT)
				flail = 0.5
			else:
				var since: float = t - KillTimeline.RIP_AT
				yaw += 0.35 * exp(-since * 5.0) * sin(since * 30.0) * _camera_side
				flail = 1.0 * exp(-since * 1.2)
			curl = 0.2
		KillTimeline.Stage.GUT_STAB:
			var after: float = t - KillTimeline.STAB_AT
			if after < 0.0:
				feet = lift_arm
				curl = 0.15 - 0.2 * _smooth(t / KillTimeline.STAB_AT)
				flail = 0.3
			else:
				feet = lift_arm.lerp(stab_end, _ease_out(clampf(after / 0.45, 0.0, 1.0)))
				curl = 0.6 + 0.35 * exp(-after * 4.0)
				flail = 0.5 * exp(-after * 2.0)
		KillTimeline.Stage.HEAD_EAT:
			# Her legs draw the body in, upright, to where her neck can reach its head.
			var k: float = _smooth(clampf(t / (KillTimeline.BITE_AT * 0.7), 0.0, 1.0))
			feet = stab_end.lerp(_bite_feet, k)
			curl = lerpf(0.6, 0.05, k)
			arch = 0.25 * k
			flail = 0.4 * k
			if t >= KillTimeline.BITE_AT:
				var since: float = t - KillTimeline.BITE_AT
				arch = 0.25 - 0.2 * _ease_out(clampf(since / 0.6, 0.0, 1.0))
				flail = 0.9 * exp(-since * 2.5)
		KillTimeline.Stage.DONE:
			var fall: float = _ease_in(clampf(t / KillTimeline.LAND_AT, 0.0, 1.0))
			feet = _bite_feet.lerp(_land, fall)
			lying = fall
			arch = 0.2 * (1.0 - fall)
	if body != null:
		body.global_position = feet
		body.rotation.y = yaw
		body.set_lying(lying)
		var pose: KillPose = body.pose
		if pose != null:
			pose.clock = time
			pose.pull = pull
			pose.pull_toward = _pull_direction()
			pose.curl = curl
			pose.arch = arch
			pose.flail = flail
	_pose_cow(t)
	if camera != null:
		_frame_camera(t)


## Points her pose (`KillCowPose`): both legs into the body, one of them first on the arm and then in the belly; her
## neck out to the head for the bite.
func _pose_cow(t: float) -> void:
	if _cow_pose == null or not is_instance_valid(_cow_pose):
		return
	_cow_pose.stretch = LEG_STRETCH
	var hold: float = 1.0
	var jaw: float = 0.0
	var bite: float = 0.0
	match stage:
		KillTimeline.Stage.CATCH:
			hold = _smooth(timeline.progress(stage, time))
		KillTimeline.Stage.DONE:
			hold = 1.0 - _smooth(clampf(t / KillTimeline.LAND_AT, 0.0, 1.0))
	for leg: int in 2:
		_cow_pose.reach[leg] = hold
		_set_leg(leg, _torso_point(leg), _into_side(leg))
	if body == null:
		_cow_pose.bite = 0.0
		_cow_pose.jaw = 0.0
		return
	match stage:
		KillTimeline.Stage.ARM_RIP:
			_pose_rip_leg(t)
		KillTimeline.Stage.GUT_STAB:
			_pose_stab_leg(t)
		KillTimeline.Stage.HEAD_EAT:
			var reach_from: float = KillTimeline.BITE_AT * 0.35
			if t < KillTimeline.BITE_AT:
				bite = _smooth((t - reach_from) / (KillTimeline.BITE_AT - reach_from))
				jaw = _smooth((t - reach_from) / (KillTimeline.BITE_AT - reach_from - 0.12))
				_bitten_at = _head_point()
			else:
				var since: float = t - KillTimeline.BITE_AT
				# Shut at once on the head, then she draws back chewing.
				bite = 1.0 - _smooth((since - 0.25) / 0.8)
				jaw = 0.0 if since < 0.25 else 0.3 * maxf(0.0, sin((since - 0.25) * 16.0)) * bite
	_cow_pose.bite = bite
	_cow_pose.jaw = jaw
	_cow_pose.head_target = _bitten_at
	_cow_pose.snout = (_away + Vector3.UP * BITE_SLOPE).normalized()


## The tearing leg: into the arm, pulling with it, after the rip a moment after the flying arm, then back to the body.
func _pose_rip_leg(t: float) -> void:
	var leg: int = _rip_leg
	var elbow: Vector3 = body.bone_position(StringName(("forearm." + ("r" if event.arm_side == 0 else "l"))))
	var from_above: Vector3 = (-_leg_out[leg] * 0.85 + Vector3.DOWN * 0.35).normalized()
	if t < KillTimeline.RIP_AT:
		var on_arm: float = _smooth(t / 0.3)
		_set_leg(leg, _torso_point(leg).lerp(elbow, on_arm), _into_side(leg).slerp(from_above, on_arm))
		return
	var since: float = t - KillTimeline.RIP_AT
	var arm: Node3D = remains.node_of(event.id + "_arm") if remains != null else null
	var away_from_arm: float = _smooth((since - 0.2) / 0.4)
	var follow: Vector3 = arm.global_position if arm != null and is_instance_valid(arm) else elbow
	_set_leg(leg, follow.lerp(_torso_point(leg), away_from_arm), from_above.slerp(_into_side(leg), away_from_arm))


## The tearing leg again: drawn up and back, then driven into the belly from the front, out through the back.
func _pose_stab_leg(t: float) -> void:
	var leg: int = _rip_leg
	var belly: Vector3 = body.belly()
	var raised: Vector3 = belly + Vector3.UP * 1.1 + _toward_cow() * 0.35 + _leg_out[leg] * 0.5
	var down_in: Vector3 = (_away * 0.8 + Vector3.DOWN * 0.45 - _leg_out[leg] * 0.2).normalized()
	if t < KillTimeline.STAB_AT:
		var wind: float = _smooth(t / KillTimeline.STAB_AT)
		_set_leg(leg, _torso_point(leg).lerp(raised, wind), _into_side(leg).slerp(down_in, wind))
		return
	var drive: float = _ease_out((t - KillTimeline.STAB_AT) / 0.1)
	_set_leg(leg, raised.lerp(belly + _away * 0.22, drive), down_in)


func _set_leg(leg: int, tip: Vector3, entry: Vector3) -> void:
	_cow_pose.tips[leg] = tip
	_cow_pose.entries[leg] = entry


## Where a holding leg's claw ends: just past the middle of the torso from its own side.
func _torso_point(leg: int) -> Vector3:
	if body == null:
		return _land + Vector3.UP * 0.3
	var chest: Vector3 = body.bone_position(&"chest") if body.pose != null and body.pose.bone(&"chest") >= 0 else body.chest()
	var spine: Vector3 = body.bone_position(&"spine") if body.pose != null and body.pose.bone(&"spine") >= 0 else body.belly()
	return chest.lerp(spine, 0.6) - _leg_out[leg] * 0.06


## A holding leg comes in from its own side and from above.
func _into_side(leg: int) -> Vector3:
	return (-_leg_out[leg] * 0.9 + Vector3.DOWN * 0.2 + _away * 0.15).normalized()


## The middle of the victim's head (its joint at the neck, a little up the head).
func _head_point() -> Vector3:
	if body == null:
		return _bitten_at
	return body.part_position(KillPose.HEAD) + body.global_basis.y * 0.12


func _frame_camera(_t: float) -> void:
	var side: Vector3 = _right() * _camera_side
	var subject: Vector3 = body.chest() if body != null else _land + Vector3.UP * 0.3
	var mouth: Vector3 = _mouth_point()
	# The victim nearer the middle of the picture and the camera a little behind them, so her flank does not fill it.
	var mid: Vector3 = subject.lerp(mouth, 0.25)
	var distance: float = 2.9
	var back: float = 1.6
	var height: float = 0.6
	var focus: Vector3 = mid
	camera.want_fov = 62.0
	match stage:
		KillTimeline.Stage.ARM_RIP:
			distance = 2.6
			back = 1.3
			height = 0.5
			if body != null:
				focus = body.part_position(KillPose.arm_part(event.arm_side)).lerp(mid, 0.4)
		KillTimeline.Stage.GUT_STAB:
			distance = 2.7
			back = 1.2
			height = 0.35
			if body != null:
				focus = body.belly().lerp(mid, 0.3)
		KillTimeline.Stage.HEAD_EAT:
			distance = 2.4
			back = 0.9
			height = 0.7
			focus = _bitten_at.lerp(mouth, 0.3) if body != null else mouth
			camera.want_fov = 58.0
		KillTimeline.Stage.DONE:
			camera.want_position = _land + side * 1.9 + _away * 1.5 + Vector3.UP * 2.6
			camera.want_focus = _land + _away * 0.9 + Vector3.UP * 0.2
			return
	camera.want_position = mid + side * distance + _away * back + Vector3.UP * height
	camera.want_focus = focus


## Blood lives in the level's store, so specks in the air land even when the scene ends a moment later.
func _fx_parent() -> Node:
	return remains if remains != null and is_instance_valid(remains) else self


func _shake(amount: float) -> void:
	if camera != null:
		camera.add_trauma(amount)


# ---- geometry, from the event only -------------------------------------------------------------------------------

func _plan_geometry() -> void:
	var flat: Vector3 = event.victim_at - event.cow_at
	flat.y = 0.0
	_away = flat.normalized() if flat.length() > 0.05 else Vector3.FORWARD.rotated(Vector3.UP, event.cow_yaw)
	# The body faces her: its forward (-Z) along -_away.
	_face_yaw = atan2(_away.x, _away.z)
	var gap: float = clampf(flat.length(), GRAB_MIN, GRAB_MAX)
	var centre: Vector3 = Vector3(event.cow_at.x, event.victim_at.y, event.cow_at.z)
	_grab = centre + _away * gap
	_bite_feet = centre + _away * BITE_DISTANCE + Vector3.UP * LIFT_BITE
	_land = _floor_under(centre + _away * (BITE_DISTANCE + LAND_BACK))
	# Her .L legs are on her left, which is the victim's right as it faces her; the arm on that side is that leg's to tear.
	_leg_out = [_right(), -_right()]
	_rip_leg = 0 if event.arm_side == 0 else 1
	_bitten_at = _bite_feet + Vector3.UP * 1.6


func _mouth_point() -> Vector3:
	if _cow_pose != null and is_instance_valid(_cow_pose) and _cow_pose.is_inside_tree():
		return _cow_pose.mouth()
	return Vector3(event.cow_at.x, event.cow_at.y + MOUTH_HEIGHT, event.cow_at.z) + _away * MOUTH_FORWARD


## The level's floor under a point (static geometry, layer 1: the same on every peer), or the victim's floor.
func _floor_under(point: Vector3) -> Vector3:
	var fallback: Vector3 = Vector3(point.x, event.victim_at.y, point.z)
	if not is_inside_tree() or get_world_3d() == null:
		return fallback
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(point + Vector3.UP * 1.5, point + Vector3.DOWN * 4.0, 1)
	if cow != null and is_instance_valid(cow):
		query.exclude = [cow.get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	return hit["position"] as Vector3 if not hit.is_empty() else fallback


func _toward_cow() -> Vector3:
	return -_away


## The body's right, as it faces her.
func _right() -> Vector3:
	return (-_away).cross(Vector3.UP).normalized()


## Where the torn arm is pulled: out to its side, a little toward her and up.
func _pull_direction() -> Vector3:
	var outward: Vector3 = _right() * (1.0 if event.arm_side == 0 else -1.0)
	return (outward * 0.9 + _toward_cow() * 0.25 + Vector3.UP * 0.35).normalized()


## Her side of the scene: the spider model (built now if she has not shown it yet) gets this scene's pose.
func _take_cow() -> void:
	if cow == null or not is_instance_valid(cow) or cow.form == null:
		return
	cow.form.reach_for(null)
	var reach: Node = cow.form.find_child("LegReach", true, false)
	var skeleton: Skeleton3D = reach.get_parent() as Skeleton3D if reach != null else null
	if skeleton == null:
		return
	_cow_pose = KillCowPose.take(skeleton)
	_pose_cow(0.0)


## Gives her her own legs and neck back.
func _free_cow() -> void:
	if _cow_pose != null and is_instance_valid(_cow_pose):
		_cow_pose.detach()
	_cow_pose = null


static func _smooth(x: float) -> float:
	var t: float = clampf(x, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func _ease_out(x: float) -> float:
	var t: float = clampf(x, 0.0, 1.0)
	return 1.0 - (1.0 - t) * (1.0 - t)


static func _ease_in(x: float) -> float:
	var t: float = clampf(x, 0.0, 1.0)
	return t * t


# ---- the victim's real body and controls -----------------------------------------------------------------------

## The victim's own body is hidden on every peer while the copy plays; its owner loses control, the torch and the HUD.
func _hold_victim() -> void:
	if victim == null or not is_instance_valid(victim) or _held:
		return
	_held = true
	(victim.get_node(^"%Body") as Node3D).visible = false
	if not victim.is_multiplayer_authority():
		return
	_was_locked = victim.input_locked
	victim.input_locked = true
	victim.inventory.process_mode = Node.PROCESS_MODE_DISABLED
	(victim.get_node(^"%Flashlight") as Flashlight).set_on(false)
	for node: Node in get_tree().get_nodes_in_group(CutscenePlayer.HUD_GROUP):
		var item: CanvasItem = node as CanvasItem
		if item != null:
			_hidden_huds[item.get_instance_id()] = item.visible
			item.visible = false


## Gives everything back (`show_body`: the victim lives on, so their real body appears again).
func _release_victim(show_body: bool) -> void:
	if not _held:
		return
	_held = false
	if camera != null:
		camera.give_back()
	for id: int in _hidden_huds:
		var item: CanvasItem = instance_from_id(id) as CanvasItem
		if item != null and is_instance_valid(item):
			item.visible = _hidden_huds[id]
	_hidden_huds.clear()
	if victim == null or not is_instance_valid(victim):
		return
	if show_body and not victim.is_dead:
		(victim.get_node(^"%Body") as Node3D).visible = true
	if victim.is_multiplayer_authority():
		victim.input_locked = _was_locked
		victim.inventory.process_mode = Node.PROCESS_MODE_INHERIT


# ---- endings ----------------------------------------------------------------------------------------------------

func _complete() -> void:
	ending = Ending.COMPLETE
	if is_victim_peer() and not victim.is_dead:
		# The host's word (the victim is dead) is on its way; the camera stays on the body until it comes.
		_waiting = true
		_wait_left = DEATH_WAIT
		finished.emit(self)
		return
	finished.emit(self)
	_close()


func _wait_for_death(delta: float) -> void:
	_wait_left -= delta
	if victim == null or not is_instance_valid(victim) or victim.is_dead or _wait_left <= 0.0:
		_waiting = false
		_close()


## Ends the scene before its time (see the class notes). The host decides RESCUED or COMMITTED on its own clock; a peer
## whose clock ran a little ahead and already tore the arm off takes that arm back on a rescue, so it matches the host.
func end_early(how: Ending) -> void:
	if is_over() or timeline == null:
		return
	if how == Ending.RESCUED and _ripped_at >= 0.0 and remains != null:
		remains.discard(event.id + "_arm")
	match how:
		Ending.COMMITTED:
			_skip_to_drop()
			ending = Ending.NONE
			# The drop and the corpse still play (quickly), then the scene completes as usual.
			return
		_:
			ending = how
			_free_cow()
			if body != null:
				body.queue_free()
				body = null
			finished.emit(self)
			_close(how == Ending.RESCUED)


## Jumps to the body's drop: what was skipped (the arm, the head) still happens, without its effects.
func _skip_to_drop() -> void:
	var drop_at: float = timeline.start_of(KillTimeline.Stage.DONE)
	if time >= drop_at:
		return
	_quiet = true
	time = drop_at
	_advance()
	_quiet = false
	_pose_now()


func _close(show_body: bool = false) -> void:
	_free_cow()
	_release_victim(show_body)
	queue_free()


func _exit_tree() -> void:
	# Freed with the level (a reload, a level change) in the middle: whoever was held gets their body and controls back
	# (alive: only `set_dead` would show a dead body again).
	_free_cow()
	_release_victim(true)
