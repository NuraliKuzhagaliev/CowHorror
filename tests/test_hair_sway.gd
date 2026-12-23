extends GutTest
## Playtest of 2026-12-23, change 18: the long hair hangs at rest, streams back gently with speed, never stands up or goes
## through the back, never stretches, and looks the same at any frame rate (HairSway).

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const UPRIGHT: Basis = Basis.IDENTITY


## The angle from the plumb after riding at `pace` (towards -Z) for so long at so many frames a second.
func _swung(pace: float, seconds: float, fps: float) -> Vector3:
	var direction: Vector3 = Vector3.DOWN
	var moving: Vector3 = Vector3.ZERO
	for frame: int in int(round(seconds * fps)):
		var goal: Vector3 = HairSway.hanging(Vector3(0.0, 0.0, -pace), Vector3.ZERO, 1.0, Vector2.ZERO)
		var next: Array[Vector3] = HairSway.swing_to(direction, moving, goal, HairSway.SWING[0], 1.0 / fps)
		direction = next[0]
		moving = next[1]
	return direction


func test_it_hangs_at_rest_and_streams_back_with_speed() -> void:
	assert_almost_eq(_swung(0.0, 2.0, 60.0).angle_to(Vector3.DOWN), 0.0, 0.01)
	var last: float = 0.0
	for pace: float in [1.5, 3.0, 5.0, 7.0]:
		var hung: Vector3 = _swung(pace, 3.0, 60.0)
		assert_gt(hung.z, 0.0, "back from the way they go")
		assert_gt(hung.angle_to(Vector3.DOWN), last, "more at %.1f m/s" % pace)
		last = hung.angle_to(Vector3.DOWN)
	assert_lt(last, HairSway.WIND_LIFT, "gently: it never stands off like a board")


func test_the_same_swing_at_30_and_144_frames() -> void:
	for seconds: float in [0.1, 0.3, 0.6, 1.5]:
		assert_lt(_swung(6.5, seconds, 30.0).distance_to(_swung(6.5, seconds, 150.0)), 0.001, "after %.1f s" % seconds)


func test_it_stays_on_the_back_and_never_points_up() -> void:
	for way: Vector3 in [Vector3.UP, Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT, Vector3(0.5, 0.3, 0.8)] as Array[Vector3]:
		var kept: Vector3 = HairSway.on_the_back(way.normalized(), UPRIGHT)
		assert_almost_eq(kept.length(), 1.0, 0.001)
		assert_lt(kept.y, 0.0, "%s: down" % way)
		assert_lt(kept.z, 0.0, "%s: behind the back (the model faces +Z)" % way)
		assert_lt(absf(kept.x), HairSway.MAX_ASIDE + 0.01, "%s: not over a shoulder" % way)


## A rider's back leans so far that hair would lie on it at any speed: the wind raises the ends a little.
func test_the_wind_raises_it_off_a_riders_back() -> void:
	var leaning: Basis = Basis(Vector3.RIGHT, deg_to_rad(50.0))
	var still: Vector3 = HairSway.on_the_back(Vector3.DOWN, leaning, 0.0)
	var blown: Vector3 = HairSway.on_the_back(Vector3.DOWN, leaning, deg_to_rad(12.0))
	assert_almost_eq(rad_to_deg(still.angle_to(blown)), 12.0, 0.5)
	assert_gt(blown.y, still.y, "up, off the back")
	assert_lt(blown.y, 0.0, "and never above the level")


func test_only_the_long_haired_one_has_it() -> void:
	for character: int in 4:
		var player: Player = PLAYER.instantiate() as Player
		player.name = "2"
		player.character = character
		add_child_autofree(player)
		assert_eq(player.find_children("HairSway", "HairSway", true, false).size(), 1 if character == 3 else 0, "character %d" % character)
		player.free()


func test_a_joint_bends_only_so_far() -> void:
	assert_eq(HairSway.bent(Vector3.DOWN, Vector3(0.0, -1.0, 0.1).normalized()), Vector3(0.0, -1.0, 0.1).normalized(), "a small bend is left alone")
	var far: Vector3 = HairSway.bent(Vector3.BACK, Vector3.DOWN)
	assert_almost_eq(far.angle_to(Vector3.BACK), HairSway.MAX_BEND, 0.001)
	assert_lt(far.y, 0.0, "towards where it wanted to go")


## A bone's end is laid on the line of the back, wherever within that line its length ends.
func test_it_lies_on_the_line_of_the_back() -> void:
	var line: PackedVector3Array = [Vector3.ZERO, Vector3(0.0, -0.1, -0.05), Vector3(0.0, -0.2, -0.1), Vector3(0.0, -0.4, -0.1)]
	assert_almost_eq(HairSway.lies_at(Vector3.ZERO, 0.15, line, UPRIGHT), atan2(0.05, 0.1), 0.001)
	assert_almost_eq(HairSway.lies_at(line[2], 0.1, line, UPRIGHT), 0.0, 0.001, "straight down below the bend")
	assert_almost_eq(HairSway.lies_at(line[2] + Vector3.FORWARD * 0.05, 0.1, line, UPRIGHT), -atan2(0.05, 0.0866), 0.01, "back onto it from outside")


## Every point of the hair hangs on the chain with weights that add up to one.
func test_the_weights_add_up() -> void:
	var skeleton: Skeleton3D = _hair_of(_kira()).get_skeleton()
	var joints: Array[HairStrands.Joint] = HairStrands._joints(skeleton)
	for y: float in [1.6, 1.5, 1.35, 1.262, 1.2, 1.1, 1.0, 0.87] as Array[float]:
		for x: float in [-0.2, -0.11, -0.05, 0.0, 0.03, 0.11, 0.21] as Array[float]:
			var sum: float = 0.0
			var shares: Dictionary[int, float] = HairStrands.shared_out(Vector3(x, y, -0.15), joints)
			for joint: int in shares:
				assert_between(joint, 0, joints.size() - 1)
				sum += shares[joint]
			assert_almost_eq(sum, 1.0, 0.001, "at %.2f, %.2f" % [x, y])


## The finer chain changes nothing about the model at rest: every point of the head mesh is skinned to where it was.
func test_the_look_at_rest_is_unchanged() -> void:
	var hair: HairSway = _hair_of(_kira())
	var skeleton: Skeleton3D = hair.get_skeleton()
	var checked: int = 0
	for node: Node in skeleton.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		if HairStrands._bind_of(part.skin, skeleton, HairStrands.OLD[0]) < 0 or part.skin.get_bind_count() < 10:
			continue
		var arrays: Array = part.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var each: int = floori(float(bones.size()) / points.size())
		var worst: float = 0.0
		for index: int in points.size():
			var at: Vector3 = Vector3.ZERO
			for slot: int in range(index * each, (index + 1) * each):
				if weights[slot] > 0.0:
					var bind: int = bones[slot]
					var bone: int = skeleton.find_bone(part.skin.get_bind_name(bind))
					bone = part.skin.get_bind_bone(bind) if bone < 0 else bone
					at += skeleton.get_bone_global_rest(bone) * part.skin.get_bind_pose(bind) * points[index] * weights[slot]
			worst = maxf(worst, at.distance_to(points[index]))
		assert_lt(worst, 0.002, str(part.name))
		checked += 1
	assert_gt(checked, 0)


## The owner's complaint: on a bike the hair stood off her as one stiff board. It bends along the back, and the ends hang.
func test_on_a_bike_it_curves() -> void:
	var player: Player = _kira()
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	add_child_autofree(bike)
	bike.set_physics_process(false)
	bike.occupants[0] = 2
	var animator: CharacterAnimator = player.get_node(^"%Animator") as CharacterAnimator
	animator.ride = bike
	animator.ride_seat = 0
	animator.ride_peer = 2
	animator.seated = true
	for frame: int in 120:
		await get_tree().physics_frame
		player.velocity = Vector3.FORWARD * 6.5
		player.global_position += player.velocity / 60.0
		bike.global_transform = player.global_transform
		bike.speed = 6.5
		animator.update(player.velocity, false, 0.0, 0.0, 1.0 / 60.0)
	var hair: HairSway = _hair_of(player)
	assert_gt(rad_to_deg(hair.direction(0).angle_to(hair.direction(4))), 25.0, "the ends go another way than the roots")
	assert_lt(hair.direction(4).y, hair.direction(1).y, "they droop")
	assert_gt(hair.direction(4).z, 0.0, "and still stream back")
	var ends: Array[Vector3] = []
	for index: int in hair.joints().size():
		if hair.joints()[index].row == 4:
			ends.append(hair._direction[index])
	assert_gt(rad_to_deg(ends[0].angle_to(ends[2])), 5.0, "the strands are not parallel")


func test_the_strands_are_turned_never_stretched() -> void:
	var player: Player = _kira()
	var hair: HairSway = _hair_of(player)
	var skeleton: Skeleton3D = hair.get_skeleton()
	var rest: Array[float] = []
	for joint: HairStrands.Joint in hair.joints():
		rest.append(0.0 if joint.above < 0 else skeleton.get_bone_rest(joint.bone).origin.length())
	var worst: Array[float] = [0.0]
	var measure: Callable = func() -> void:
		for index: int in rest.size():
			var joint: HairStrands.Joint = hair.joints()[index]
			if joint.above >= 0:
				var above: Vector3 = skeleton.get_bone_global_pose(hair.joints()[joint.above].bone).origin
				worst[0] = maxf(worst[0], absf(skeleton.get_bone_global_pose(joint.bone).origin.distance_to(above) - rest[index]))
	skeleton.skeleton_updated.connect(measure)
	for frame: int in 90:
		await get_tree().physics_frame
		player.global_position.z -= 0.1 if frame < 45 else 0.0
		player.rotation.y = sin(frame * 0.2)
	skeleton.skeleton_updated.disconnect(measure)
	assert_lt(worst[0], 0.005)


func _kira() -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = "2"
	player.character = 3
	add_child_autofree(player)
	player.set_physics_process(false)
	(player.get_node(^"Sync") as PlayerSync).set_physics_process(false)
	return player


func _hair_of(player: Player) -> HairSway:
	return player.find_children("HairSway", "HairSway", true, false)[0] as HairSway
