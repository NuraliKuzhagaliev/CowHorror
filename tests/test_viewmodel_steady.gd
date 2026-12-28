extends GutTest
## What the viewer holds stays still in their view while they run: the item in the hand and the hand itself are
## placed every rendered frame from where the body is drawn (physics interpolation on), not from the last physics
## tick, so they do not step at the beat of the frame and tick rates. And the running head bob is small and smooth.

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const ITEM_SCENE: PackedScene = preload("res://game/items/world_item.tscn")
const CAMERA_FEEL: GDScript = preload("res://game/player/camera_feel.gd")
## How far the held item may wander in the view between frames of a steady run (metres).
const STEADY: float = 0.01


func _floor() -> void:
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(400.0, 1.0, 400.0)
	shape.shape = box
	ground.add_child(shape)
	add_child_autofree(ground)
	ground.global_position = Vector3(0.0, -0.5, 0.0)


func after_each() -> void:
	for action: StringName in [&"move_forward", &"sprint"]:
		Input.action_release(action)


func test_a_held_bottle_stays_still_in_the_view_while_running() -> void:
	_floor()
	var player: Player = PLAYER_SCENE.instantiate() as Player
	player.name = "1"
	player.character = 1
	add_child_autofree(player)
	var item: WorldItem = ITEM_SCENE.instantiate() as WorldItem
	item.data = load("res://game/items/data/bottle.tres") as ItemData
	add_child_autofree(item)
	item._apply_held(1)
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	await wait_seconds(1.2)
	var pose: InteractionPose = (player.get_node(^"%Animator") as CharacterAnimator).pose_modifier()
	var skeleton: Skeleton3D = pose.get_skeleton()
	var palm_bone: int = pose.rig.hand_item[RigMeasure.RIGHT]
	# What is drawn: the body and the item where the renderer puts them this frame, seen from the camera.
	var palms: Array[Vector3] = []
	var items: Array[Vector3] = []
	var measure: Callable = func() -> void:
		var eyes: Transform3D = player.view_transform().affine_inverse()
		var drawn_body: Transform3D = skeleton.get_global_transform_interpolated()
		palms.append(eyes * (drawn_body * skeleton.get_bone_global_pose(palm_bone).origin))
		items.append(eyes * item.get_global_transform_interpolated().origin)
	skeleton.skeleton_updated.connect(measure)
	await wait_seconds(0.6)
	skeleton.skeleton_updated.disconnect(measure)
	assert_gt(Vector2(player.velocity.x, player.velocity.z).length(), 4.0, "running")
	assert_gt(palms.size(), 10)
	var worst_palm: float = 0.0
	var worst_item: float = 0.0
	for i: int in range(1, palms.size()):
		worst_palm = maxf(worst_palm, palms[i].distance_to(palms[i - 1]))
		worst_item = maxf(worst_item, items[i].distance_to(items[i - 1]))
	gut.p("frames %d, worst step in the view: palm %.4f m, bottle %.4f m" % [palms.size(), worst_palm, worst_item])
	assert_lt(worst_palm, STEADY, "the drawn hand does not step in the view")
	assert_lt(worst_item, STEADY, "the drawn bottle does not step in the view")


func test_the_head_bob_is_small_at_a_sprint() -> void:
	assert_almost_eq(CAMERA_FEEL.bob_height(3.74), 0.015, 0.0001, "a walk bobs 1.5 cm either way")
	assert_almost_eq(CAMERA_FEEL.bob_height(5.2), 0.006, 0.0001, "a sprint only 0.6 cm")
	assert_lt(CAMERA_FEEL.bob_height(5.2), CAMERA_FEEL.bob_height(3.74))


## On another peer a carrier's body is drawn between network snapshots and physics ticks; the hand and the bottle are
## placed from the drawn head, so they keep step with the drawn body.
func test_a_remote_carriers_hand_and_bottle_keep_step_with_the_drawn_body() -> void:
	_floor()
	var player: Player = PLAYER_SCENE.instantiate() as Player
	player.name = "2"
	player.character = 1
	add_child_autofree(player)
	assert_false(player.is_multiplayer_authority(), "someone else's player")
	var item: WorldItem = ITEM_SCENE.instantiate() as WorldItem
	item.data = load("res://game/items/data/bottle.tres") as ItemData
	add_child_autofree(item)
	item._apply_held(2)
	var sync: PlayerSync = null
	for child: Node in player.get_children():
		if child is PlayerSync:
			sync = child as PlayerSync
	assert_not_null(sync)
	var travel: Dictionary = {"z": 0.0}
	var feed: Callable = func() -> void:
		travel.z -= 5.0 / 60.0
		sync._interpolator.push(sync._now(), Vector3(0.0, 0.0, travel.z), 0.0)
	get_tree().physics_frame.connect(feed)
	await wait_seconds(1.0)
	var pose: InteractionPose = (player.get_node(^"%Animator") as CharacterAnimator).pose_modifier()
	var skeleton: Skeleton3D = pose.get_skeleton()
	var palm_bone: int = pose.rig.hand_item[RigMeasure.RIGHT]
	var palms: Array[Vector3] = []
	var items: Array[Vector3] = []
	var measure: Callable = func() -> void:
		var drawn_body: Transform3D = skeleton.get_global_transform_interpolated()
		palms.append(skeleton.get_bone_global_pose(palm_bone).origin)
		items.append(drawn_body.affine_inverse() * item.get_global_transform_interpolated().origin)
	skeleton.skeleton_updated.connect(measure)
	await wait_seconds(0.6)
	skeleton.skeleton_updated.disconnect(measure)
	get_tree().physics_frame.disconnect(feed)
	assert_lt(player.global_position.z, -2.0, "the body ran")
	assert_gt(palms.size(), 10)
	var worst_palm: float = 0.0
	var worst_item: float = 0.0
	for i: int in range(1, palms.size()):
		worst_palm = maxf(worst_palm, palms[i].distance_to(palms[i - 1]))
		worst_item = maxf(worst_item, items[i].distance_to(items[i - 1]))
	gut.p("remote: frames %d, worst step on the body: palm %.4f m, bottle %.4f m" % [palms.size(), worst_palm, worst_item])
	assert_lt(worst_palm, STEADY, "the hand keeps step with the drawn body")
	assert_lt(worst_item, STEADY, "the bottle keeps step with the drawn body")


func test_the_own_body_shader_is_the_world_shader_plus_the_neck_ball() -> void:
	var base: String = OwnBodyLook.BASE.code
	var code: String = OwnBodyLook.variant_code(base)
	assert_ne(code, "", "the world shader still takes the additions")
	assert_true(code.contains("instance uniform vec4 psx_hide_sphere"))
	assert_true(code.contains("discard;"))
	assert_false(base.contains("discard"), "the world shader itself never discards (early depth stays)")
	assert_true(code.contains("BONE_INDICES"), "the arms are told from the trunk")
	assert_eq(code.replace(OwnBodyLook.ARMS, "").replace(OwnBodyLook.DECLARE, "").replace(OwnBodyLook.IN_VERTEX, "").replace(OwnBodyLook.IN_FRAGMENT, ""), base, "nothing else changes")
	assert_eq(OwnBodyLook.variant_code("shader_type spatial;"), "", "a changed base is noticed, not half patched")


func test_only_the_viewers_own_body_gets_the_neck_shader() -> void:
	var own: Player = PLAYER_SCENE.instantiate() as Player
	own.name = "1"
	own.character = 1
	add_child_autofree(own)
	var other: Player = PLAYER_SCENE.instantiate() as Player
	other.name = "2"
	other.character = 2
	add_child_autofree(other)
	await wait_process_frames(2)
	assert_gt(_count_own_shader(own), 0, "the own body hides its neck")
	assert_eq(_count_own_shader(other), 0, "someone else's body is drawn whole")


func _count_own_shader(player: Player) -> int:
	var found: int = 0
	for node: Node in player.get_node(^"%Body").find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		for surface: int in mesh.get_surface_override_material_count():
			var material: ShaderMaterial = mesh.get_surface_override_material(surface) as ShaderMaterial
			if material != null and material.shader == OwnBodyLook.variant():
				found += 1
	return found
