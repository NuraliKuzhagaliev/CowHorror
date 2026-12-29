extends GutTest
## Doors are worked by hand: every door has something to take on both sides, the hand is on it while the door opens and
## while it shuts, and the door waits for the hand.

const DOOR: PackedScene = preload("res://game/interaction/door.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
## The palm is on the handle within this (metres).
const ON_HANDLE: float = 0.04

var _door: Door
var _player: Player


func _stage(kind: DoorHandle.Kind, back: float = 0.0) -> void:
	var branch: Node3D = add_child_autofree(Node3D.new()) as Node3D
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(10.0, 1.0, 10.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	branch.add_child(ground)
	_door = DOOR.instantiate() as Door
	_door.handles = kind
	_door.position = Vector3(-0.49, 0.0, -0.85)
	branch.add_child(_door)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.character = 1
	_player.position = Vector3(0.12, 0.05, back)
	branch.add_child(_player)
	await wait_seconds(0.5)


## As Interactor does it: everybody sees the gesture, the host moves the door.
func _use() -> void:
	(_player.get_node(^"Sync") as PlayerSync).gesture(&"door", _handle().global_position)
	_door.call(&"_on_interacted", _player)


func _handle() -> DoorHandle:
	return DoorHandle.nearest(get_tree(), _door.global_transform * Vector3(0.84, 1.0, 0.0), _player.global_position)


## The nearest the palm comes to where it takes the handle while the gesture runs, and the share of the door's swing
## during which it is there.
func _hold(handle: DoorHandle) -> Vector2:
	var pose: InteractionPose = (_player.get_node(^"%Animator") as CharacterAnimator).pose_modifier()
	var skeleton: Skeleton3D = pose.get_skeleton()
	var best: float = INF
	var held: int = 0
	var moving: int = 0
	var angle: float = _door.rotation.y
	var until: int = Time.get_ticks_msec() + int(PosePlanner.HANDLE_SECONDS * 1000.0)
	while Time.get_ticks_msec() < until:
		await skeleton.skeleton_updated
		var palm: Vector3 = RigMeasure.shown(skeleton) * skeleton.get_bone_global_pose(pose.rig.hand_item[RigMeasure.RIGHT]).origin
		var gap: float = palm.distance_to(handle.global_transform * handle.grip(RigMeasure.RIGHT).contact)
		best = minf(best, gap)
		if not is_equal_approx(angle, _door.rotation.y):
			moving += 1
			held += 1 if gap < ON_HANDLE * 1.25 else 0
		angle = _door.rotation.y
	return Vector2(best, float(held) / maxf(moving, 1.0))


func test_the_hand_takes_every_kind_of_handle_to_open_and_to_shut() -> void:
	for kind: DoorHandle.Kind in [DoorHandle.Kind.LEVER, DoorHandle.Kind.PULL, DoorHandle.Kind.BAR]:
		await _stage(kind)
		var handle: DoorHandle = _handle()
		assert_not_null(handle)
		_use()
		var hold: Vector2 = await _hold(handle)
		assert_lt(hold.x, ON_HANDLE, "%s: the hand is on it to open" % DoorHandle.Kind.keys()[kind])
		assert_gt(hold.y, 0.3, "%s: and pushes it for a good part of the swing" % DoorHandle.Kind.keys()[kind])
		await wait_seconds(1.0)
		assert_true(_door.is_open)
		handle = _handle()
		assert_not_null(handle, "an open door still has a handle on the player's side")
		_use()
		hold = await _hold(handle)
		assert_lt(hold.x, ON_HANDLE, "%s: the hand is on it to shut" % DoorHandle.Kind.keys()[kind])
		assert_gt(hold.y, 0.3, "%s: and draws it shut" % DoorHandle.Kind.keys()[kind])
		await wait_seconds(1.0)
		assert_false(_door.is_open)
		_player.get_parent().free()


func test_the_hand_gets_there_from_a_step_back() -> void:
	await _stage(DoorHandle.Kind.LEVER, 0.35)
	var handle: DoorHandle = _handle()
	_use()
	assert_lt((await _hold(handle)).x, ON_HANDLE * 1.5)


func test_a_door_worked_by_hand_starts_slowly_and_ends_shut_slowly() -> void:
	for opening: bool in [true, false]:
		assert_almost_eq(Door.swing_share(0.0, opening), 0.0, 0.0001)
		assert_almost_eq(Door.swing_share(1.0, opening), 1.0, 0.0001)
		var last: float = 0.0
		for i: int in 101:
			var share: float = Door.swing_share(i / 100.0, opening)
			assert_true(share >= last - 0.0001 and share <= 1.0001, "never back, never past (%s at %d)" % [opening, i])
			assert_lt(share - last, 0.04, "no jump (%s at %d)" % [opening, i])
			last = share
	assert_lt(Door.swing_share(0.4, true), 0.2)
	assert_gt(Door.swing_share(0.6, false), 0.8)


func _give(item_name: StringName) -> WorldItem:
	var item: WorldItem = (load("res://game/items/world_item.tscn") as PackedScene).instantiate() as WorldItem
	item.data = load("res://game/items/data/%s.tres" % item_name) as ItemData
	_player.get_parent().add_child(item)
	item.call(&"_apply_held", 1)
	return item


func _driver() -> InteractionDriver:
	return (_player.get_node(^"%Animator") as CharacterAnimator).get(&"_driver") as InteractionDriver


func test_using_a_door_again_does_not_throw_the_body_back() -> void:
	await _stage(DoorHandle.Kind.LEVER, 0.35)
	var driver: InteractionDriver = _driver()
	driver.is_own = false
	_use()
	await wait_seconds(0.35)
	var before: float = driver.reach_slide
	assert_gt(before, 0.2)
	_use()
	await wait_physics_frames(1)
	assert_gt(driver.reach_slide, before - 0.08)
	assert_gt(driver.current_targets().arm_weight[RigMeasure.RIGHT], 0.9, "the hand is still there")


func test_a_hand_at_work_does_not_twitch_between_two_words_of_it() -> void:
	await _stage(DoorHandle.Kind.LEVER)
	var sync: PlayerSync = _player.get_node(^"Sync") as PlayerSync
	var at: Vector3 = _player.global_position + Vector3(0.1, 1.1, -0.7)
	var least: float = 1.0
	for word: int in 3:
		sync.gesture(&"work", at)
		var until: int = Time.get_ticks_msec() + int(Interactor.WORK_EVERY * 1000.0)
		while Time.get_ticks_msec() < until:
			await wait_physics_frames(1)
			if word > 0:
				least = minf(least, _driver().current_targets().arm_weight[RigMeasure.RIGHT])
	assert_gt(least, 0.95)


## From the wheel to the pump: told of another handle the working hand takes that one, and a handle that moves is kept.
func test_a_hand_at_work_goes_over_to_another_handle() -> void:
	await _stage(DoorHandle.Kind.LEVER)
	var sync: PlayerSync = _player.get_node(^"Sync") as PlayerSync
	var bars: Array[DoorHandle] = []
	for aside: float in [0.0, 0.5]:
		var bar: Node3D = add_child_autofree(Node3D.new())
		bar.global_position = _player.global_position + Vector3(aside, 0.9, -0.6)
		bars.append(DoorHandle.on(bar, DoorHandle.Kind.RAIL, Transform3D.IDENTITY, true))
	sync.gesture(&"work", bars[0].global_position)
	assert_eq(_driver()._gesture_handle, bars[0])
	(bars[0].get_parent() as Node3D).position += Vector3(0.05, 0.05, 0.0)
	sync.gesture(&"work", bars[0].global_position)
	assert_eq(_driver()._gesture_handle, bars[0])
	sync.gesture(&"work", bars[1].global_position)
	assert_eq(_driver()._gesture_handle, bars[1])
	assert_eq(_driver().gesture_kind, InteractionDriver.Gesture.WORK)


func test_only_a_door_is_taken_by_its_handle() -> void:
	await _stage(DoorHandle.Kind.LEVER)
	assert_eq(Interactor.gesture_of(_door.get_node(^"%Interactable") as Interactable), &"door")
	(_player.get_node(^"Sync") as PlayerSync).gesture(&"interact", _handle().global_position)
	assert_eq(_driver().gesture_kind, InteractionDriver.Gesture.REACH, "a note beside a door is not its handle")


func test_the_left_hand_helps_when_the_right_one_is_full() -> void:
	await _stage(DoorHandle.Kind.LEVER)
	var item: WorldItem = _give(&"canister")
	await wait_seconds(0.5)
	var body: Node3D = (_player.get_node(^"%Animator") as CharacterAnimator).pose_modifier().get_skeleton()
	var before: Vector3 = body.to_local(item.global_position)
	_use()
	await wait_seconds(0.3)
	assert_gt(_driver().current_targets().arm_weight[RigMeasure.LEFT], 0.9, "the free hand does it")
	assert_lt(body.to_local(item.global_position).distance_to(before), 0.12, "the canister hangs where it was on the body")


func test_the_light_never_leaves_its_hand_for_a_door() -> void:
	await _stage(DoorHandle.Kind.LEVER)
	var hands: HeldHands = (_player.get_node(^"%Animator") as CharacterAnimator).pose_modifier().hands
	var item: WorldItem = _give(&"bottle")
	(_player.get_node(^"%Flashlight") as Flashlight).set_on(true)
	await wait_seconds(0.8)
	assert_eq(hands.torch_side(), RigMeasure.LEFT)
	assert_gt(hands.torch_amount, 0.9)
	_use()
	await wait_seconds(0.3)
	assert_gt(_driver().current_targets().arm_weight[RigMeasure.RIGHT], 0.9, "the right hand goes with what it holds")
	assert_gt(hands.torch_amount, 0.9, "the light stays up")
	var pose: InteractionPose = (_player.get_node(^"%Animator") as CharacterAnimator).pose_modifier()
	var palm: Vector3 = RigMeasure.shown(pose.get_skeleton()) * pose.rig.to_skeleton(pose.hand_position[RigMeasure.RIGHT])
	assert_lt(item.global_position.distance_to(palm), 0.12, "the bottle is still in the hand")


func test_the_door_waits_for_the_hand() -> void:
	await _stage(DoorHandle.Kind.LEVER)
	var shut: float = _door.rotation.y
	_use()
	await wait_physics_frames(4)
	assert_almost_eq(_door.rotation.y, shut, 0.001, "the hand is still on its way")
	await wait_seconds(1.0)
	assert_gt(absf(_door.rotation.y - shut), deg_to_rad(90.0))


func test_every_door_of_the_farm_has_a_handle_on_both_faces_of_its_own_mesh() -> void:
	var holder: Node3D = FarmsteadKit.place(add_child_autofree(Node3D.new()) as Node3D)
	await wait_process_frames(2)
	var doors: int = 0
	for node: Node in holder.find_children("*", "Door", true, false):
		var door: Door = node as Door
		doors += 1
		var handles: Array[Node] = door.find_children("*", "DoorHandle", true, false)
		assert_eq(handles.size(), 2, "%s: one on each side" % door.name)
		if String(door.name).contains("Cage"):
			assert_eq(door.handles, DoorHandle.Kind.BAR, "%s is taken by its own bar" % door.name)
		for handle: DoorHandle in handles:
			assert_lt(_gap_to_leaf(door, handle), 0.02, "%s %s stands on the leaf" % [door.name, handle.name])
	assert_eq(doors, FarmsteadKit.DOORS.size())


## How far the handle's foot is from the leaf (metres): behind the bar by its stand-off, or the bar itself in a cage.
func _gap_to_leaf(door: Door, handle: DoorHandle) -> float:
	var foot: float = 0.0 if handle.kind == DoorHandle.Kind.BAR else DoorHandle.STAND_OFF
	var at: Vector3 = handle.global_transform * Vector3(0.0, 0.0, -foot)
	var least: float = INF
	for node: Node in door.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if handle.is_ancestor_of(mesh) or mesh.get_parent() is DoorHandle or mesh.get_parent().get_parent() is DoorHandle:
			continue
		var local: Vector3 = mesh.global_transform.affine_inverse() * at
		var faces: PackedVector3Array = mesh.mesh.get_faces()
		for i: int in range(0, faces.size(), 3):
			least = minf(least, _to_triangle(local, faces[i], faces[i + 1], faces[i + 2]))
	return least


static func _to_triangle(point: Vector3, a: Vector3, b: Vector3, c: Vector3) -> float:
	var least: float = INF
	for edge: Array in [[a, b], [b, c], [c, a]]:
		least = minf(least, point.distance_to(Geometry3D.get_closest_point_to_segment(point, edge[0] as Vector3, edge[1] as Vector3)))
	var normal: Vector3 = (b - a).cross(c - a).normalized()
	var off: float = (point - a).dot(normal)
	# Through the plane from one side to the other, also when the point lies exactly on it (a flat leaf).
	var on_plane: Vector3 = point - normal * off
	if Geometry3D.segment_intersects_triangle(on_plane - normal * 0.01, on_plane + normal * 0.01, a, b, c) != null:
		least = minf(least, absf(off))
	return least
