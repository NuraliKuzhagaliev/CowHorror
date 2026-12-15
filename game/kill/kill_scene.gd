class_name KillScene
extends Node3D
## One kill, played on one peer (docs/KILL_SCENE.md). Every peer makes its own `KillScene` from the same `KillEvent` and
## runs it on its own clock, so everybody sees the same stages at the same moments with nothing else sent: the victim's
## real body is hidden and a copy of it (`KillBody`) is dragged, turned, torn and eaten here; the cow's claws reach for
## points this scene moves. The victim's peer also gets the kill camera. The remains (the arm, then the corpse) are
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

## The body is dragged to this far in front of her (metres, flat), or left where it is when closer.
const GRAB_MIN: float = 1.25
const GRAB_MAX: float = 1.6
## Feet above the floor while she holds the body up.
const LIFT_CATCH: float = 0.12
const LIFT_ARM: float = 0.22
const LIFT_STAB: float = 0.5
## Her mouth: this far in front of her and this high (the spider form's jaw), and the victim's neck above the feet.
const MOUTH_FORWARD: float = 1.05
const MOUTH_HEIGHT: float = 1.35
const NECK_HEIGHT: float = 1.45
## The body lands a little away from her.
const LAND_BACK: float = 0.35
## Feet off the floor while she holds the body out to her mouth.
const LIFT_MOUTH: float = 0.3
## The claws aim this high above the point they are given (`ZorkaLegReach.CHEST_HEIGHT`).
const CLAW_LIFT: float = ZorkaLegReach.CHEST_HEIGHT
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
var _claw: Node3D
## From her to the victim, flat; the victim's yaw that faces her; the floor where the body lands.
var _away: Vector3 = Vector3.BACK
var _face_yaw: float = 0.0
var _grab: Vector3 = Vector3.ZERO
var _mouth_feet: Vector3 = Vector3.ZERO
## How far the body is tipped toward her mouth so its neck meets her jaw.
var _mouth_lean: float = 0.0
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
	_claw = Node3D.new()
	_claw.name = "Claw"
	add_child(_claw)
	_claw.global_position = body.chest() - Vector3.UP * CLAW_LIFT
	_hold_victim()
	if is_victim_peer():
		camera = KillCamera.new()
		camera.name = "KillCamera"
		add_child(camera)
	_reach(_claw)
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
		KillTimeline.Stage.HEAD_EAT:
			if cow != null and is_instance_valid(cow) and cow.form != null:
				cow.form.cue(ZorkaClips.Intent.ATTACK)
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
		KillTimeline.MOMENT_DROP:
			_reach(null)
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
	var lean: float = 0.0
	var pull: float = 0.0
	var curl: float = 0.0
	var arch: float = 0.0
	var flail: float = 0.0
	var t: float = timeline.into(stage, time)
	var p: float = timeline.progress(stage, time)
	var lift_arm: Vector3 = _grab + Vector3.UP * LIFT_ARM
	var stab_end: Vector3 = _grab + Vector3.UP * LIFT_STAB - _away * 0.15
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
			var k: float = _smooth(clampf(t / KillTimeline.BITE_AT, 0.0, 1.0))
			feet = stab_end.lerp(_mouth_feet, k)
			lean = _mouth_lean * k
			curl = lerpf(0.6, 0.0, k)
			arch = 0.8 * k
			if t >= KillTimeline.BITE_AT:
				var since: float = t - KillTimeline.BITE_AT
				arch = 0.8 - 0.5 * _ease_out(clampf(since / 0.6, 0.0, 1.0))
				flail = 0.8 * exp(-since * 2.5)
		KillTimeline.Stage.DONE:
			var fall: float = _ease_in(clampf(t / KillTimeline.LAND_AT, 0.0, 1.0))
			feet = _mouth_feet.lerp(_land, fall)
			lying = fall
			lean = _mouth_lean * (1.0 - fall)
			arch = 0.3 * (1.0 - fall)
	if body != null:
		body.global_position = feet
		body.rotation.y = yaw
		body.set_lying(lying, lean)
		var pose: KillPose = body.pose
		if pose != null:
			pose.clock = time
			pose.pull = pull
			pose.pull_toward = _pull_direction()
			pose.curl = curl
			pose.arch = arch
			pose.flail = flail
	_claw.global_position = _claw_target(t) - Vector3.UP * CLAW_LIFT
	if camera != null:
		_frame_camera(t)


## Where the claws go now (before `CLAW_LIFT` is taken off).
func _claw_target(t: float) -> Vector3:
	if body == null:
		return _land + Vector3.UP
	match stage:
		KillTimeline.Stage.ARM_RIP:
			if t < KillTimeline.RIP_AT:
				var part: StringName = KillPose.arm_part(event.arm_side)
				return body.part_position(part) + _pull_direction() * 0.55
			var arm: Node3D = remains.node_of(event.id + "_arm") if remains != null else null
			if arm != null and t < KillTimeline.RIP_AT + 0.25:
				return arm.global_position
			return body.chest()
		KillTimeline.Stage.GUT_STAB:
			if t < KillTimeline.STAB_AT:
				var wind: float = _smooth(t / KillTimeline.STAB_AT)
				return body.belly() + (_toward_cow() * 0.6 + Vector3.UP * 0.35) * wind
			return body.belly() - _toward_cow() * 0.15
		KillTimeline.Stage.HEAD_EAT:
			return body.belly()
	return body.chest()


func _frame_camera(_t: float) -> void:
	var side: Vector3 = _right() * _camera_side
	var subject: Vector3 = body.chest() if body != null else _land + Vector3.UP * 0.3
	var mouth: Vector3 = _mouth_point()
	# The victim nearer the middle of the picture and the camera a little behind them, so her flank does not fill it.
	var mid: Vector3 = subject.lerp(mouth, 0.25)
	var distance: float = 2.6
	var back: float = 1.5
	var height: float = 0.55
	var focus: Vector3 = mid
	camera.want_fov = 60.0
	match stage:
		KillTimeline.Stage.ARM_RIP:
			distance = 2.2
			back = 1.1
			height = 0.4
			if body != null:
				focus = body.part_position(KillPose.arm_part(event.arm_side)).lerp(mid, 0.4)
		KillTimeline.Stage.GUT_STAB:
			distance = 2.3
			back = 1.0
			height = 0.2
			if body != null:
				focus = body.belly().lerp(mid, 0.3)
		KillTimeline.Stage.HEAD_EAT:
			distance = 2.0
			back = 0.7
			height = 0.55
			focus = subject.lerp(mouth, 0.6)
			camera.want_fov = 55.0
		KillTimeline.Stage.DONE:
			camera.want_position = _land + side * 1.7 + _away * 1.4 + Vector3.UP * 2.6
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
	_grab = Vector3(event.cow_at.x, event.victim_at.y, event.cow_at.z) + _away * gap
	# Her jaw is lower than a standing neck: the body is held out tipped toward her, neck at the jaw, feet off the floor.
	var mouth: Vector3 = _mouth_point()
	var floor_y: float = event.victim_at.y
	var rise: float = clampf((mouth.y - floor_y - LIFT_MOUTH) / NECK_HEIGHT, -1.0, 1.0)
	_mouth_lean = acos(rise)
	_mouth_feet = Vector3(mouth.x, floor_y + LIFT_MOUTH, mouth.z) + _away * (NECK_HEIGHT * sin(_mouth_lean) + 0.08)
	_land = _floor_under(Vector3(event.cow_at.x, event.victim_at.y, event.cow_at.z) + _away * (GRAB_MAX + LAND_BACK))


func _mouth_point() -> Vector3:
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


## Where the torn arm is pulled: out to its side, toward her, a little up.
func _pull_direction() -> Vector3:
	var outward: Vector3 = _right() * (1.0 if event.arm_side == 0 else -1.0)
	return (outward * 0.8 + _toward_cow() * 0.6 + Vector3.UP * 0.3).normalized()


func _reach(target: Node3D) -> void:
	if cow == null or not is_instance_valid(cow) or cow.form == null:
		return
	if target != null:
		cow.form.reach_for(target)
	else:
		cow.form.retract()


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
			_reach(null)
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
	_release_victim(show_body)
	queue_free()


func _exit_tree() -> void:
	# Freed with the level (a reload, a level change) in the middle: whoever was held gets their body and controls back
	# (alive: only `set_dead` would show a dead body again).
	_release_victim(true)
