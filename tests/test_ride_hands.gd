extends GutTest
## A rider of the human rig (its body rides on baked clips) still grips the bike: both palms on the bar ends, turned
## palm down, and they stay there when the bars turn.

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
## A palm lies on top of its grip: within this of the grip marker (metres).
const ON_GRIP: float = 0.05


## The viewer's own player boarded on a bike of its own (each in its own branch: the player's name is its peer id).
func _rider(character: int) -> Array:
	var branch: Node3D = add_child_autofree(Node3D.new()) as Node3D
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(4.0, 1.0, 4.0)
	shape.shape = box
	ground.add_child(shape)
	branch.add_child(ground)
	ground.global_position = Vector3(6.0 * character, -0.5, 0.0)
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	branch.add_child(bike)
	bike.global_position = Vector3(6.0 * character, 0.0, 0.0)
	var player: Player = PLAYER_SCENE.instantiate() as Player
	player.name = "1"
	player.character = character
	branch.add_child(player)
	bike.occupants[0] = 1
	player.board(bike, 0)
	return [player, bike]


## Where each palm is drawn (world), read while the skeleton reports its final pose.
func _palms(player: Player) -> Array[Vector3]:
	var pose: InteractionPose = (player.get_node(^"%Animator") as CharacterAnimator).pose_modifier()
	var skeleton: Skeleton3D = pose.get_skeleton()
	var out: Array[Vector3] = []
	var measure: Callable = func() -> void:
		out.clear()
		for side: int in 2:
			var bone: int = pose.rig.hand_item[side]
			out.append(RigMeasure.shown(skeleton) * skeleton.get_bone_global_pose(bone).origin)
	skeleton.skeleton_updated.connect(measure)
	await wait_process_frames(3)
	skeleton.skeleton_updated.disconnect(measure)
	return out


## Which way each palm faces (world), read the same way.
func _palm_normals(player: Player) -> Array[Vector3]:
	var pose: InteractionPose = (player.get_node(^"%Animator") as CharacterAnimator).pose_modifier()
	var skeleton: Skeleton3D = pose.get_skeleton()
	var out: Array[Vector3] = []
	var measure: Callable = func() -> void:
		out.clear()
		for side: int in 2:
			var hand: Basis = RigMeasure.shown(skeleton).basis * skeleton.get_bone_global_pose(pose.rig.hand[side]).basis
			out.append((hand * pose.rig.palm_normal[side]).normalized())
	skeleton.skeleton_updated.connect(measure)
	await wait_process_frames(3)
	skeleton.skeleton_updated.disconnect(measure)
	return out


## How far each hand is bent from its forearm (radians).
func _wrist_bends(player: Player) -> Array[float]:
	var pose: InteractionPose = (player.get_node(^"%Animator") as CharacterAnimator).pose_modifier()
	var skeleton: Skeleton3D = pose.get_skeleton()
	var out: Array[float] = []
	await skeleton.skeleton_updated
	for side: int in 2:
		var hand: Transform3D = skeleton.get_bone_global_pose(pose.rig.hand[side])
		var forearm: Vector3 = hand.origin - skeleton.get_bone_global_pose(pose.rig.forearm[side]).origin
		out.append(forearm.angle_to(hand.basis * pose.rig.finger_dir[side]))
	return out


func _gap(player: Player, bike: Vehicle) -> Array[float]:
	var palms: Array[Vector3] = await _palms(player)
	var gaps: Array[float] = []
	for side: int in 2:
		var marker: StringName = RideMarkers.GRIP_LEFT if side == RigMeasure.LEFT else RideMarkers.GRIP_RIGHT
		gaps.append(palms[side].distance_to(RideMarkers.find(bike, marker).global_position) if palms.size() == 2 else INF)
	return gaps


func test_a_human_rider_holds_both_grips() -> void:
	for character: int in [1, 2, 3]:
		var made: Array = _rider(character)
		var player: Player = made[0]
		var bike: Vehicle = made[1]
		await wait_physics_frames(45)
		var animator: CharacterAnimator = player.get_node(^"%Animator") as CharacterAnimator
		assert_true(animator.seated, "character %d is seated" % character)
		var targets: PoseTargets = animator.current_targets()
		assert_gt(targets.hand_weight[RigMeasure.RIGHT], 0.9, "character %d: the hands are turned onto the grips" % character)
		var gaps: Array[float] = await _gap(player, bike)
		for side: int in 2:
			assert_lt(gaps[side], ON_GRIP, "character %d side %d: the palm is on the grip" % [character, side])
		var normals: Array[Vector3] = await _palm_normals(player)
		for side: int in normals.size():
			var inwards: Vector3 = Vector3.RIGHT if side == RigMeasure.LEFT else Vector3.LEFT
			assert_gt(normals[side].dot((inwards + Vector3.DOWN * 0.45).normalized()), 0.9, "character %d side %d: the palm lies on the grip from outside and above" % [character, side])
			var bent: float = 0.0
			for joint: int in range(3, HandRig.THUMB_SWING):
				bent += targets.hand_shape[side][joint]
			assert_gt(bent / 4.0, deg_to_rad(80.0), "character %d side %d: the four fingers close round the grip" % [character, side])
		for bend: float in await _wrist_bends(player):
			assert_lt(bend, deg_to_rad(55.0), "character %d: the wrist goes on from the forearm" % character)


func test_the_hands_stay_on_the_grips_while_steering() -> void:
	var made: Array = _rider(1)
	var player: Player = made[0]
	var bike: Vehicle = made[1]
	await wait_physics_frames(30)
	for i: int in 40:
		bike.rotation.y += 1.2 / 60.0
		await wait_physics_frames(1)
	assert_gt(absf(bike.limb.steer), 0.02, "the bars are turned")
	var gaps: Array[float] = await _gap(player, bike)
	for side: int in 2:
		assert_lt(gaps[side], ON_GRIP, "side %d: still on its grip" % side)


func test_getting_off_lets_go_of_the_bars() -> void:
	var made: Array = _rider(2)
	var player: Player = made[0]
	var bike: Vehicle = made[1]
	await wait_physics_frames(30)
	var animator: CharacterAnimator = player.get_node(^"%Animator") as CharacterAnimator
	assert_gt(animator.current_targets().hand_weight[RigMeasure.RIGHT], 0.9, "riding: hands on the bars")
	bike.occupants[0] = 0
	player.leave_vehicle(bike.global_position + Vector3(1.2, 0.0, 0.0))
	await wait_physics_frames(60)
	var targets: PoseTargets = animator.current_targets()
	assert_false(animator.seated, "off the bike")
	assert_lt(targets.hand_weight[RigMeasure.RIGHT], 0.05, "the hands no longer turn to the bars")
	assert_lt(targets.arm_weight[RigMeasure.RIGHT], 0.05, "the arms are free")
	assert_lt(absf(targets.lean_pitch), deg_to_rad(5.0), "the rider's lean is gone")


func test_a_driver_holds_the_rim_and_it_turns_with_the_steering() -> void:
	var made: Array = _rider(2)
	var player: Player = made[0]
	var branch: Node3D = player.get_parent() as Node3D
	player.leave_vehicle(Vector3(12.0, 0.0, 0.0))
	(made[1] as Vehicle).free()
	var car: Vehicle = Vehicle.create(Vehicle.Kind.CAR)
	branch.add_child(car)
	car.global_position = Vector3(12.0, 0.0, 0.0)
	car.occupants[0] = 1
	player.board(car, 0)
	await wait_seconds(0.8)
	var wheel: Node3D = RideMarkers.find(car, RideMarkers.WHEEL)
	var rim: Node3D = wheel.get_node(NodePath(RideMarkers.WHEEL_RIM)) as Node3D
	for palm: Vector3 in await _palms(player):
		assert_between(palm.distance_to(wheel.global_position), 0.1, 0.26, "the palm is on the rim")
	var before: Basis = rim.basis
	for i: int in 30:
		car.rotation.y += 1.0 / 60.0
		await wait_physics_frames(1)
	assert_false(rim.basis.is_equal_approx(before), "the rim turns")
