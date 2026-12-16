extends GutTest
## The body as others see it while moving: the trunk leans into speed, braking, turns and slopes; the chest turns after
## the head; the feet stand on steps instead of floating or sinking.

const BODIES: Array[String] = [
	"res://assets/models/characters/timur_skater/timur_skater.glb", "res://assets/models/characters/p2/char_p2.glb",
]


func _walker(path: String) -> Dictionary:
	var holder: Node3D = add_child_autofree(Node3D.new()) as Node3D
	var model: Node3D = (load(path) as PackedScene).instantiate() as Node3D
	var turned: Node3D = Node3D.new()
	holder.add_child(turned)
	turned.add_child(model)
	if HumanRig.is_human(model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D):
		model.rotation.y = HumanRig.MODEL_YAW
	var animator: CharacterAnimator = CharacterAnimator.new()
	holder.add_child(animator)
	animator.setup(turned, false)
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	return {"animator": animator, "skeleton": skeleton, "holder": holder}


func _context(velocity: Vector3, yaw: float = 0.0) -> InteractionContext:
	var context: InteractionContext = InteractionContext.new()
	context.velocity = velocity
	context.body_yaw = yaw
	context.look_yaw = yaw
	return context


func _lean(driver: InteractionDriver, from: Vector3, to: Vector3, yaw_step: float = 0.0) -> PoseTargets:
	var targets: PoseTargets = PoseTargets.new()
	var yaw: float = 0.0
	for i: int in 30:
		var velocity: Vector3 = from.lerp(to, float(i) / 29.0)
		yaw += yaw_step
		targets = PoseTargets.new()
		driver._plan_motion(_context(velocity, yaw), targets, 1.0 / 60.0)
	return targets


func test_the_trunk_leans_forward_speeding_up_and_back_braking() -> void:
	var speeding: PoseTargets = _lean(InteractionDriver.new(), Vector3.ZERO, Vector3(0, 0, -5.2))
	assert_gt(speeding.lean_pitch, deg_to_rad(4.0), "forward while speeding up")
	var braking: PoseTargets = _lean(InteractionDriver.new(), Vector3(0, 0, -5.2), Vector3.ZERO)
	assert_lt(braking.lean_pitch, speeding.lean_pitch - deg_to_rad(4.0), "back while braking")


func test_the_trunk_leans_into_a_turn() -> void:
	var left: PoseTargets = _lean(InteractionDriver.new(), Vector3(0, 0, -4.0), Vector3(0, 0, -4.0), 0.04)
	assert_lt(left.lean_roll, -deg_to_rad(2.0), "a left turn leans left")
	var right: PoseTargets = _lean(InteractionDriver.new(), Vector3(0, 0, -4.0), Vector3(0, 0, -4.0), -0.04)
	assert_gt(right.lean_roll, deg_to_rad(2.0), "a right turn leans right")


func test_the_trunk_leans_into_a_climb() -> void:
	var flat: PoseTargets = _lean(InteractionDriver.new(), Vector3(0, 0, -3.0), Vector3(0, 0, -3.0))
	var uphill: PoseTargets = _lean(InteractionDriver.new(), Vector3(0, 1.0, -3.0), Vector3(0, 1.0, -3.0))
	assert_gt(uphill.lean_pitch, flat.lean_pitch + deg_to_rad(3.0))


func test_the_chest_takes_a_share_of_the_head_turn() -> void:
	var context: InteractionContext = _context(Vector3.ZERO)
	context.twist = 0.8
	var targets: PoseTargets = PoseTargets.new()
	InteractionDriver.new()._plan_motion(context, targets, 1.0 / 60.0)
	assert_almost_eq(targets.spine_yaw, 0.8 * InteractionDriver.SPINE_TWIST_SHARE, 0.0001)


func test_a_foot_on_a_step_stands_on_it_for_both_rigs() -> void:
	for path: String in BODIES:
		var walker: Dictionary = _walker(path)
		var holder: Node3D = walker["holder"]
		holder.global_position = Vector3(10.0 * BODIES.find(path), 0.0, 0.0)
		var step: StaticBody3D = StaticBody3D.new()
		var shape: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(0.4, 0.18, 0.8)
		shape.shape = box
		step.add_child(shape)
		add_child_autofree(step)
		# Under the right foot only (the right side is +X while facing -Z).
		step.global_position = holder.global_position + Vector3(0.27, 0.09, 0.0)
		var animator: CharacterAnimator = walker["animator"]
		for i: int in 40:
			animator.update(Vector3.ZERO, false, 0.0, 0.0, 1.0 / 60.0)
			await wait_physics_frames(1)
		var skeleton: Skeleton3D = walker["skeleton"]
		var feet: FootPlanter = skeleton.get_node(^"FootPlanter") as FootPlanter
		assert_almost_eq(feet.offsets[RigMeasure.RIGHT], 0.18, 0.02, "%s right foot raised onto the step" % path.get_file())
		assert_almost_eq(feet.offsets[RigMeasure.LEFT], 0.0, 0.02, "%s left foot stays on the floor" % path.get_file())


func test_no_planting_in_the_air() -> void:
	var walker: Dictionary = _walker(BODIES[1])
	var animator: CharacterAnimator = walker["animator"]
	for i: int in 20:
		animator.update(Vector3(0.0, 4.0, 0.0), false, 0.0, 0.0, 1.0 / 60.0)
		await wait_physics_frames(1)
	var feet: FootPlanter = (walker["skeleton"] as Skeleton3D).get_node(^"FootPlanter") as FootPlanter
	assert_false(feet.grounded)


func _box(center: Vector3, size: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child_autofree(body)
	body.global_position = center


## The feet run before the hands: when a foot off the edge of a step lowers the hips, the arm is solved on the lowered
## body, so the torch stays in the palm the skeleton finally shows.
func test_the_torch_stays_in_the_palm_when_the_hips_come_down_for_both_rigs() -> void:
	for path: String in BODIES:
		var walker: Dictionary = _walker(path)
		var holder: Node3D = walker["holder"]
		var skeleton: Skeleton3D = walker["skeleton"]
		var animator: CharacterAnimator = walker["animator"]
		var base: Vector3 = Vector3(30.0 + 10.0 * BODIES.find(path), 0.0, 0.0)
		_box(base + Vector3(0.0, -0.5, 0.0), Vector3(3.0, 1.0, 3.0))
		# The body stands at the step's height; only the right foot has the step under it, the left hangs over the floor.
		_box(base + Vector3(0.27, 0.09, 0.0), Vector3(0.4, 0.18, 0.8))
		holder.global_position = base + Vector3(0.0, 0.18, 0.0)
		var eyes: Callable = func() -> Transform3D:
			return Transform3D(Basis.IDENTITY, holder.global_position + Vector3(0.0, 1.6, 0.0))
		animator.view_source = eyes
		animator.light_on = true
		for i: int in 45:
			animator.update(Vector3.ZERO, false, 0.0, 0.0, 1.0 / 60.0)
			await wait_physics_frames(1)
		var feet: FootPlanter = skeleton.get_node(^"FootPlanter") as FootPlanter
		var pose: InteractionPose = animator.pose_modifier()
		assert_lt(feet.get_index(), pose.get_index(), "%s: the feet are planted before the hands" % path.get_file())
		assert_lt(feet.hips_drop, -0.1, "%s: the hips came down to the foot on the floor" % path.get_file())
		assert_true(animator.torch_in_hand(), "%s: the torch is up" % path.get_file())
		var rig: RigMeasure = pose.rig
		var torch: Node3D = animator.get_node(^"HandTorch") as Node3D
		var grip: ItemGrip = ItemGrip.torch(ItemGrip.bounds_of(torch))
		var side: int = RigMeasure.RIGHT
		# The posed bones are only readable while the skeleton reports its final pose.
		var seen: Array[float] = []
		var measure: Callable = func() -> void:
			var palm: Vector3 = skeleton.get_bone_global_pose(rig.hand_item[side]).origin if rig.has_hands() \
				else skeleton.get_bone_global_pose(rig.forearm[side]) * rig.forearm_vec[side]
			var local: Vector3 = torch.global_transform.affine_inverse() * (RigMeasure.shown(skeleton) * palm)
			# A hand's palm lies on the torch's skin; a rig without hands puts its palm point at the grip point.
			seen.append(grip.surface_distance(local) if rig.has_hands() else 0.0)
			seen.append(local.distance_to(grip.palm))
		skeleton.skeleton_updated.connect(measure)
		await wait_process_frames(3)
		skeleton.skeleton_updated.disconnect(measure)
		assert_gt(seen.size(), 1)
		if seen.size() > 1:
			var thickness: float = minf(grip.bounds.size.x, minf(grip.bounds.size.y, grip.bounds.size.z))
			assert_lt(absf(seen[-2]), 0.015, "%s: the torch's skin touches the final palm" % path.get_file())
			assert_lt(seen[-1], (thickness / 2.0 + 0.03) if rig.has_hands() else 0.015, "%s: at the torch's grip" % path.get_file())


## A rider's head takes the whole turn and the chest stays with the seat, so the two never add up past the neck.
func test_a_rider_turns_the_head_not_the_chest() -> void:
	var context: InteractionContext = _context(Vector3(0.0, 0.0, -4.0))
	context.twist = 0.8
	context.vehicle = autofree(Vehicle.create(Vehicle.Kind.BIKE)) as Vehicle
	var targets: PoseTargets = PoseTargets.new()
	InteractionDriver.new()._plan_motion(context, targets, 1.0 / 60.0)
	assert_eq(targets.spine_yaw, 0.0, "no chest share")
	assert_eq(targets.lean_pitch, 0.0, "no running lean on a seat")
