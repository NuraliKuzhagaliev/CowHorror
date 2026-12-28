extends GutTest
## On hands and knees: under a tunnel's roof of 1.1 m nobody's head goes through it, the palms and the knees are on the
## ground, and whether one crawls every peer sees from the roof itself.

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const TICK: float = 1.0 / 60.0


class Mover:
	extends Node3D
	var animator: CharacterAnimator
	var velocity: Vector3 = Vector3.ZERO

	func _physics_process(delta: float) -> void:
		global_position += velocity * delta
		animator.clock.crawls = true
		animator.update(velocity, true, 0.0, 0.0, delta)


func after_each() -> void:
	Input.action_release(&"crouch")
	Input.action_release(&"move_forward")


func _slab(center: Vector3, size: Vector3) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child_autofree(body)
	body.global_position = center
	return body


## The highest point of a drawn body, skinned by hand (world).
func _top_of(model: Node3D, skeleton: Skeleton3D) -> float:
	var top: float = -INF
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh.skin == null or not mesh.visible:
			continue
		var bones: Array[Transform3D] = []
		for bind: int in mesh.skin.get_bind_count():
			var bone: int = skeleton.find_bone(mesh.skin.get_bind_name(bind)) if mesh.skin.get_bind_name(bind) != &"" else mesh.skin.get_bind_bone(bind)
			bones.append(skeleton.global_transform * skeleton.get_bone_global_pose(bone) * mesh.skin.get_bind_pose(bind))
		for surface: int in mesh.mesh.get_surface_count():
			var arrays: Array = mesh.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var who: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var how: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var each: int = who.size() / points.size()
			for index: int in range(0, points.size(), 3):
				var at: Vector3 = Vector3.ZERO
				for part: int in each:
					var share: float = how[index * each + part]
					if share > 0.0:
						at += bones[who[index * each + part]] * points[index] * share
				top = maxf(top, at.y)
	return top


func test_nobodys_head_goes_through_the_roof_and_the_hands_are_on_the_ground() -> void:
	_slab(Vector3(0.0, -0.5, 0.0), Vector3(60.0, 1.0, 60.0))
	for index: int in Player.BODY_MODELS.size():
		var mover: Mover = Mover.new()
		var turned: Node3D = Node3D.new()
		var model: Node3D = Player.BODY_MODELS[index].instantiate() as Node3D
		mover.add_child(turned)
		turned.add_child(model)
		add_child_autofree(mover)
		var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		if HumanRig.is_human(skeleton):
			model.rotation.y = HumanRig.MODEL_YAW
		mover.animator = CharacterAnimator.new()
		mover.animator.character = index
		mover.add_child(mover.animator)
		mover.animator.setup(turned, false)
		mover.velocity = Vector3(0.0, 0.0, -1.4)
		await wait_seconds(0.7)
		var pose: InteractionPose = mover.animator.pose_modifier()
		var seen: Dictionary = {"top": -INF, "palm": INF, "palm_off": 0.0, "knee": INF, "count": 0}
		var look: Callable = func() -> void:
			seen["count"] += 1
			if int(seen["count"]) % 40 == 1:
				seen["top"] = maxf(float(seen["top"]), _top_of(turned, skeleton))
			for side: int in 2:
				var palm: Vector3 = pose.rig.to_canon(skeleton.get_bone_global_pose(pose.rig.hand_item[side]).origin)
				var knee: Vector3 = pose.rig.to_canon(skeleton.get_bone_global_pose(pose.rig.shin[side]).origin)
				seen["palm"] = minf(float(seen["palm"]), palm.y)
				seen["knee"] = minf(float(seen["knee"]), knee.y)
				seen["palm_off"] = maxf(float(seen["palm_off"]), palm.distance_to(mover.animator.gait.crawl.palm_out[side]))
		skeleton.skeleton_updated.connect(look)
		await wait_seconds(0.8)
		skeleton.skeleton_updated.disconnect(look)
		gut.p("body %d: top %.2f m, palm %.3f m, knee %.3f m, palms off by %.3f m at most" % [index, seen["top"], seen["palm"], seen["knee"], seen["palm_off"]])
		assert_lt(float(seen["top"]), 1.05, "body %d fits a tunnel of 1.1 m" % index)
		assert_between(float(seen["palm"]), 0.0, 0.06, "body %d: a palm on the ground" % index)
		assert_between(float(seen["knee"]), 0.03, 0.10, "body %d: a knee on the ground" % index)
		assert_lt(float(seen["palm_off"]), 0.05, "body %d: the hand is where it is put" % index)
		mover.free()


func test_a_low_roof_puts_a_crouched_body_on_all_fours_and_keeps_it_there() -> void:
	_slab(Vector3(0.0, -0.5, 0.0), Vector3(40.0, 1.0, 40.0))
	_slab(Vector3(0.0, 1.6, -4.0), Vector3(6.0, 1.0, 5.0))
	Settings.crouch_toggle = false
	var player: Player = PLAYER_SCENE.instantiate() as Player
	player.name = "1"
	add_child_autofree(player)
	Input.action_press(&"crouch")
	await wait_seconds(0.6)
	assert_eq(player.gait.crawl, 0.0, "under the sky it only crouches")
	Input.action_press(&"move_forward")
	await wait_until(func() -> bool: return player.global_position.z < -3.0, 5.0)
	assert_eq(player.gait.crawl, 1.0, "under the roof it crawls")
	await wait_seconds(0.4)
	assert_almost_eq((player.get_node(^"%Stance") as Stance).eye_height, Stance.CRAWL_EYE, 0.02)
	Input.action_release(&"crouch")
	Input.action_release(&"move_forward")
	await wait_seconds(0.5)
	assert_true((player.get_node(^"%Stance") as Stance).is_crouched, "no getting up under it")
	Input.action_press(&"crouch")
	Input.action_press(&"move_forward")
	await wait_until(func() -> bool: return player.global_position.z < -7.6, 6.0)
	Input.action_release(&"move_forward")
	await wait_seconds(0.8)
	assert_eq(player.gait.crawl, 0.0, "behind it, up again")
