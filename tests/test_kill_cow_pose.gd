extends GutTest
## Her side of the kill scene (`KillCowPose`, docs/KILL_SCENE.md): the grabbing legs grow longer and put their claws where
## they are told, each knee stays on its own side, the neck reaches a head with the mouth, and her own skins come back
## when the scene lets go (every way a scene ends, and when a second scene takes her). Also the torn arm: cut bent, and
## placed exactly where the body's arm was.

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const STRETCH: float = 1.3

var _root: Node3D


func before_each() -> void:
	_root = Node3D.new()
	_root.name = "CowPoseTestRoot"
	add_child(_root)


func after_each() -> void:
	if is_instance_valid(_root):
		_root.free()
	await wait_process_frames(2)


## Her spider body at the origin facing -Z, and its skeleton.
func _spider() -> Skeleton3D:
	var form: ZorkaForm = ZorkaForm.new()
	_root.add_child(form)
	form.setup(ZorkaClips.Stage.S3)
	form.reach_for(null)
	var reach: Node = form.find_child("LegReach", true, false)
	assert_not_null(reach, "the spider model is built")
	return reach.get_parent() as Skeleton3D if reach != null else null


## A bone as drawn (after the pose: the skeleton's own getter gives it before the modifiers).
func _world(skeleton: Skeleton3D, pose: KillCowPose, bone_name: String) -> Transform3D:
	return skeleton.global_transform * pose.final_pose(skeleton.find_bone(bone_name))


func test_the_grabbing_legs_grow_reach_their_targets_and_stay_on_their_own_sides() -> void:
	var skeleton: Skeleton3D = _spider()
	if skeleton == null:
		return
	var legs_mesh: MeshInstance3D = skeleton.get_parent().find_child("zorka_spider_legs_s3", true, false) as MeshInstance3D
	var original: Skin = legs_mesh.skin
	var pose: KillCowPose = KillCowPose.new()
	pose.attach(skeleton)
	pose.stretch = STRETCH
	pose.reach = [1.0, 1.0]
	# The body 2.4 m in front of her; .L is on her left (world -X here), so it comes in from -X.
	var torso: Vector3 = Vector3(0.0, 1.4, -2.4)
	pose.tips = [torso + Vector3(0.06, 0.0, 0.0), torso - Vector3(0.06, 0.0, 0.0)]
	pose.entries = [Vector3(0.9, -0.2, -0.15).normalized(), Vector3(-0.9, -0.2, -0.15).normalized()]
	await wait_process_frames(4)
	for leg: int in 2:
		var tag: String = ".L" if leg == 0 else ".R"
		var claw: Transform3D = _world(skeleton, pose, "spider_leg_1_claw" + tag)
		var tip: Vector3 = claw.origin + claw.basis.y.normalized() * KillCowPose.CLAW_LENGTH * STRETCH
		assert_lt(tip.distance_to(pose.tips[leg]), 0.12, "claw %s ends at its target" % tag)
		var knee: Vector3 = _world(skeleton, pose, "spider_leg_1_mid" + tag).origin
		var root: Vector3 = _world(skeleton, pose, "spider_leg_1_upper" + tag).origin
		var side: float = -1.0 if leg == 0 else 1.0
		assert_gt(knee.x * side, 0.5, "knee %s stays out on its own side" % tag)
		assert_gt(knee.y, root.y - 0.1, "knee %s does not dip into her body" % tag)
		var upper_length: float = root.distance_to(knee)
		var rest_length: float = skeleton.get_bone_rest(skeleton.find_bone("spider_leg_1_mid" + tag)).origin.length()
		assert_almost_eq(upper_length, rest_length * STRETCH, 0.02, "leg %s is longer by the stretch" % tag)
	# The mesh is stretched along the bones (the skin), not by scaling the bones: thickness stays.
	var own: Skin = legs_mesh.skin
	assert_ne(own, original, "the legs got their own skin")
	var claw_bind: int = -1
	for bind: int in own.get_bind_count():
		if own.get_bind_bone(bind) == skeleton.find_bone("spider_leg_1_claw.L") or own.get_bind_name(bind) == "spider_leg_1_claw.L":
			claw_bind = bind
	assert_gt(claw_bind, -1)
	if claw_bind >= 0:
		# The copy is the original with the bone's own space scaled along Y: X and Z (thickness) untouched.
		var change: Transform3D = own.get_bind_pose(claw_bind) * original.get_bind_pose(claw_bind).affine_inverse()
		var wanted: Transform3D = Transform3D(Basis.from_scale(Vector3(1.0, STRETCH, 1.0)), Vector3.ZERO)
		assert_true(change.is_equal_approx(wanted), "bind stretched along the bone's Y only: %s" % change)
	pose.detach()
	await wait_process_frames(1)
	assert_eq(legs_mesh.skin, original, "her own skin is back")


func test_her_neck_reaches_a_head_with_her_mouth() -> void:
	var skeleton: Skeleton3D = _spider()
	if skeleton == null:
		return
	var pose: KillCowPose = KillCowPose.new()
	pose.attach(skeleton)
	var rest_mouth: Vector3 = pose.mouth()
	var head: Vector3 = Vector3(0.0, 1.85, -1.95)
	pose.bite = 1.0
	pose.jaw = 1.0
	pose.head_target = head
	pose.snout = (Vector3.FORWARD + Vector3.UP * -0.45).normalized()
	await wait_process_frames(4)
	assert_lt(pose.mouth().distance_to(head), 0.2, "her mouth is on the head")
	assert_gt(rest_mouth.distance_to(head), 0.5, "it was not there before")
	assert_gt(pose.neck_stretch(), 1.2, "her neck stretched to get there")
	assert_lte(pose.neck_stretch(), KillCowPose.NECK_STRETCH_MAX + 0.001)
	pose.detach()


func test_the_torn_arm_is_bent_and_starts_where_the_bodys_arm_was() -> void:
	var body: KillBody = KillBody.create(1)
	_root.add_child(body)
	body.global_position = Vector3(1.0, 0.0, -2.0)
	body.rotation.y = 0.7
	for side: int in 2:
		var piece: Array = KillPieces.arm_of(body, side)
		assert_eq(piece.size(), 5, "mesh, shoulder, centre, elbow, hand end")
		if piece.size() < 5:
			continue
		var shoulder: Vector3 = piece[1]
		var elbow: Vector3 = piece[3]
		var hand_end: Vector3 = piece[4]
		var bend: float = (elbow - shoulder).angle_to(hand_end - elbow)
		assert_gt(bend, 0.5, "the arm is bent at the elbow, not a stick (side %d)" % side)
	body.pose.pull_side = 0
	body.pose.pull = 1.0
	body.pose.pull_toward = Vector3(1.0, 0.4, 0.3).normalized()
	await wait_process_frames(4)
	var piece: Array = KillPieces.arm_of(body, 0)
	var at: Transform3D = KillRemains.arm_transform_from(body, 0)
	var piece_shoulder: Vector3 = at * ((piece[1] as Vector3) - (piece[2] as Vector3))
	var piece_elbow: Vector3 = at * ((piece[3] as Vector3) - (piece[2] as Vector3))
	assert_lt(piece_shoulder.distance_to(body.part_position(KillPose.ARM_RIGHT)), 0.02, "the piece's shoulder is the body's")
	assert_lt(piece_elbow.distance_to(body.bone_position(&"forearm.r")), 0.03, "and so is its elbow: no jump at the rip")
	# The forearm points the same way on the body and on the piece (the bend is the same).
	var forearm: Transform3D = body.skeleton.global_transform * body.pose.final_pose(body.skeleton, body.pose.bone(&"forearm.r"))
	var piece_hand: Vector3 = at * ((piece[4] as Vector3) - (piece[2] as Vector3))
	var angle: float = forearm.basis.y.angle_to(piece_hand - piece_elbow)
	assert_lt(angle, 0.35, "the forearm is bent the same way on both (%.2f rad)" % angle)


func test_a_second_pose_on_her_still_gives_back_her_own_skins() -> void:
	var skeleton: Skeleton3D = _spider()
	if skeleton == null:
		return
	var legs_mesh: MeshInstance3D = skeleton.get_parent().find_child("zorka_spider_legs_s3", true, false) as MeshInstance3D
	var original: Skin = legs_mesh.skin
	var first: KillCowPose = KillCowPose.take(skeleton)
	first.reach = [1.0, 1.0]
	first.stretch = STRETCH
	await wait_process_frames(2)
	var second: KillCowPose = KillCowPose.take(skeleton)
	assert_eq(legs_mesh.skin.has_meta(KillCowPose.COPY_META), true, "the second pose stretches its own copy")
	first.detach()
	await wait_process_frames(1)
	assert_true(legs_mesh.skin.has_meta(KillCowPose.COPY_META), "the first one ending late does not undo the second")
	second.detach()
	await wait_process_frames(1)
	assert_eq(legs_mesh.skin, original, "her own skin, not a copy")
	assert_eq(_poses_on(skeleton), 0)


func test_every_way_a_scene_ends_gives_her_body_back() -> void:
	var ground: StaticBody3D = StaticBody3D.new()
	_root.add_child(ground)
	var cow: Zorka = Zorka.new()
	cow.name = "Zorka"
	_root.add_child(cow)
	var player: Player = PLAYER_SCENE.instantiate() as Player
	player.name = "1"
	_root.add_child(player)
	player.global_position = Vector3(0.0, 0.05, -1.4)
	await wait_physics_frames(3)
	var store: KillRemains = KillRemains.ensure_in(_root)
	for how: int in [KillScene.Ending.RESCUED, KillScene.Ending.CANCELLED, -1]:
		var scene: KillScene = KillScene.new()
		var holder: Node3D = Node3D.new()
		_root.add_child(holder)
		holder.add_child(scene)
		scene.start(_event(), player, cow, store)
		await wait_process_frames(2)
		var skeleton: Skeleton3D = _cow_skeleton(cow)
		assert_not_null(skeleton)
		if skeleton == null:
			return
		assert_eq(_poses_on(skeleton), 1, "the scene posed her")
		assert_gt(_copies_on(skeleton), 0, "with stretched skins")
		if how >= 0:
			scene.end_early(how as KillScene.Ending)
		else:
			holder.free()  # the level goes in the middle of the scene
		await wait_process_frames(2)
		assert_eq(_poses_on(skeleton), 0, "pose gone (%d)" % how)
		assert_eq(_copies_on(skeleton), 0, "her own skins back (%d)" % how)
		if is_instance_valid(holder):
			holder.free()


func _event() -> KillEvent:
	var event: KillEvent = KillEvent.new()
	event.id = "k1_cd"
	event.victim_peer = 1
	event.character = 1
	event.cow_path = "../Zorka"
	event.victim_at = Vector3(0.0, 0.05, -1.4)
	event.cow_at = Vector3(0.0, 0.05, 0.0)
	event.seed_value = 99
	event.catch_seconds = 1.0
	return event


func _cow_skeleton(cow: Zorka) -> Skeleton3D:
	var reach: Node = cow.form.find_child("LegReach", true, false) if cow.form != null else null
	return reach.get_parent() as Skeleton3D if reach != null else null


func _poses_on(skeleton: Skeleton3D) -> int:
	var count: int = 0
	for child: Node in skeleton.get_children():
		if child is KillCowPose and not child.is_queued_for_deletion():
			count += 1
	return count


func _copies_on(skeleton: Skeleton3D) -> int:
	var count: int = 0
	for node: Node in skeleton.get_parent().find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh.skin != null and mesh.skin.has_meta(KillCowPose.COPY_META):
			count += 1
	return count
