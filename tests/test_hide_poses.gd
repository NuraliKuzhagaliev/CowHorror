extends GutTest
## Whoever hides fits into the place, seen by friends: under a table nobody's head comes through the top, flat on the
## ground nobody rises over the hay, in a wardrobe no hand comes through its doors. For both rigs.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const HEROES: Array[int] = [0, 1]
## The head bone is the bottom of the head: so much more goes above it (metres).
const SKULL: float = 0.2


func _spot(size: Vector3, pose: HideSpot.Pose) -> HideSpot:
	var spot: HideSpot = HideSpot.new()
	spot.bare = true
	spot.size = size
	spot.hide_as(pose)
	Graybox.add_interactable(spot)
	add_child_autofree(spot)
	return spot


## A friend's body in the place, a second later.
func _friend(hero: int, spot: HideSpot) -> Player:
	var friend: Player = PLAYER.instantiate() as Player
	friend.name = "2"
	friend.character = hero
	add_child_autofree(friend)
	await wait_physics_frames(2)
	friend.hiding.begin(spot, 0)
	friend.global_position = spot.slot_position(0)
	for _tick: int in 60:
		friend.animator.update(Vector3.ZERO, false, 0.0, 0.0, 1.0 / 60.0)
		await wait_physics_frames(1)
	return friend


## Where a bone is drawn: read while the pose stands, afterwards the skeleton has the bare clip again.
func _bone(friend: Player, index: int) -> Vector3:
	var skeleton: Skeleton3D = friend.animator.pose_modifier().get_skeleton()
	await skeleton.skeleton_updated
	var at: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(index).origin
	# Out of the skeleton's own signal: nobody frees it from there.
	await wait_process_frames(1)
	return at


func test_nobody_comes_through_the_top() -> void:
	var places: Array[Array] = [
		[Vector3(0.9, 0.7, 0.9), HideSpot.Pose.HUDDLE], [Vector3(0.8, 1.0, 0.8), HideSpot.Pose.HUDDLE], [Vector3(1.6, 0.5, 0.8), HideSpot.Pose.LIE],
	]
	for hero: int in HEROES:
		for place: Array in places:
			var spot: HideSpot = _spot(place[0], place[1])
			var friend: Player = await _friend(hero, spot)
			var rig: RigMeasure = friend.animator.pose_modifier().rig
			var top: float = (await _bone(friend, rig.head)).y + SKULL * (0.4 if place[1] == HideSpot.Pose.LIE else 1.0) * rig.scale
			assert_lt(top, (place[0] as Vector3).y + 0.06, "hero %d in %.1v" % [hero, place[0]])
			assert_lt(spot.eye_height, (place[0] as Vector3).y, "the own eyes are inside too")
			friend.free()
			spot.free()


func test_the_hands_stay_inside_a_wardrobe() -> void:
	for hero: int in HEROES:
		var spot: HideSpot = _spot(Vector3(0.9, 1.7, 0.5), HideSpot.Pose.STAND)
		spot.kind = HideSpot.Kind.LOCKER
		var friend: Player = await _friend(hero, spot)
		var pose: InteractionPose = friend.animator.pose_modifier()
		for side: int in 2:
			var palm: Vector3 = RigMeasure.shown(pose.get_skeleton()) * pose.rig.to_skeleton(pose.hand_position[side])
			assert_lt(absf(palm.z), 0.32, "hero %d" % hero)
			assert_lt(absf(palm.x), 0.42, "hero %d" % hero)
		friend.free()
		spot.free()


func test_the_body_keeps_still_while_the_head_looks_round() -> void:
	var spot: HideSpot = _spot(Vector3(0.8, 1.0, 0.8), HideSpot.Pose.HUDDLE)
	var friend: Player = await _friend(1, spot)
	var hips: int = friend.animator.pose_modifier().rig.hips
	var before: Vector3 = await _bone(friend, hips)
	friend.rotation.y = 0.9
	for _tick: int in 30:
		friend.animator.update(Vector3.ZERO, false, 0.9, 0.0, 1.0 / 60.0)
		await wait_physics_frames(1)
	assert_lt((await _bone(friend, hips)).distance_to(before), 0.12)


func test_every_place_of_the_farm_says_how_one_hides_there() -> void:
	var level: Node3D = add_child_autofree((load("res://levels/farmstead/farmstead.tscn") as PackedScene).instantiate()) as Node3D
	(level.get(&"story") as Node).set_physics_process(false)
	await wait_physics_frames(3)
	var spots: Array[Node] = get_tree().get_nodes_in_group(&"hide_spots")
	assert_gt(spots.size(), 20)
	for node: Node in spots:
		var spot: HideSpot = node as HideSpot
		assert_lt(spot.eye_height, spot.size.y, spot.name)
		assert_eq(spot.pose == HideSpot.Pose.STAND, spot.kind == HideSpot.Kind.LOCKER or spot.name == &"HideSilo", spot.name)
