extends Node3D
## Every item in a character's hands: the owner's view and a look from the side on one sheet, and the wrist's bend in
## numbers. Not shipped.
## godot --path . --resolution 960x540 res://tools/capture_holds.tscn -- OUT_PREFIX CHARACTER [item item ...]

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const TORCH: String = "torch"
const CELL: Vector2i = Vector2i(320, 270)
const COLUMNS: int = 4
const PAGE: int = 16


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_build_stage()
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	player.character = int(args[1])
	add_child(player)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 30.0
	add_child(camera)
	var names: PackedStringArray = args.slice(2)
	if names.is_empty():
		names.append(TORCH)
		for file: String in DirAccess.get_files_at("res://game/items/data"):
			names.append(file.get_basename())
	await get_tree().create_timer(0.4).timeout
	var own_camera: Camera3D = get_viewport().get_camera_3d()
	var cells: Array[Image] = []
	for item_name: String in names:
		var item: WorldItem = null
		(player.get_node(^"%Flashlight") as Flashlight).set_on(item_name == TORCH)
		if item_name != TORCH:
			item = ITEM.instantiate() as WorldItem
			item.data = load("res://game/items/data/%s.tres" % item_name) as ItemData
			item.name = "Held"
			add_child(item)
			item._apply_held(1)
		await get_tree().create_timer(0.75).timeout
		print("%-18s %s" % [item_name, await _wrist(player)])
		var own: Image = await _shot()
		cells.append(own.get_region(Rect2i(own.get_width() / 2 - 80, own.get_height() - 472, 560, 472)))
		var pose: InteractionPose = (player.get_node(^"%Animator") as CharacterAnimator).pose_modifier()
		var palm: Vector3 = pose.get_skeleton().global_transform * pose.rig.to_skeleton(pose.hand_position[RigMeasure.RIGHT])
		camera.global_position = palm + Vector3(1.25, 0.35, -0.75)
		camera.look_at(palm + Vector3(-0.05, 0.0, 0.1))
		camera.make_current()
		camera.reset_physics_interpolation()
		var side: Image = await _shot()
		cells.append(side.get_region(Rect2i(side.get_width() / 2 - 280, side.get_height() / 2 - 236, 560, 472)))
		own_camera.make_current()
		if item != null:
			remove_child(item)
			item.free()
	for page: int in ceili(float(names.size()) / PAGE):
		var sheet: Image = Image.create_empty(CELL.x * 2 * COLUMNS, CELL.y * 4, false, cells[0].get_format())
		for i: int in mini(PAGE, names.size() - page * PAGE):
			for view: int in 2:
				var cell: Image = cells[(page * PAGE + i) * 2 + view]
				cell.resize(CELL.x, CELL.y, Image.INTERPOLATE_BILINEAR)
				sheet.blit_rect(cell, Rect2i(Vector2i.ZERO, CELL), Vector2i((i % COLUMNS * 2 + view) * CELL.x, i / COLUMNS * CELL.y))
		sheet.save_png("%s%d.png" % [args[0], page])
		print("page ", page, ": ", names.slice(page * PAGE, page * PAGE + PAGE))
	get_tree().quit()


## Each posed hand's angle to its forearm, and the forearm's way seen from the eyes.
func _wrist(player: Player) -> String:
	var pose: InteractionPose = (player.get_node(^"%Animator") as CharacterAnimator).pose_modifier()
	var skeleton: Skeleton3D = pose.get_skeleton()
	var out: String = ""
	# The modifiers' pose can be read only while the skeleton says it is updated.
	await skeleton.skeleton_updated
	for side: int in [RigMeasure.RIGHT, RigMeasure.LEFT]:
		if pose.hands.oriented[side] < 0.5:
			continue
		var elbow: Transform3D = skeleton.get_bone_global_pose(pose.rig.forearm[side])
		var hand: Transform3D = skeleton.get_bone_global_pose(pose.rig.hand[side])
		var way: Vector3 = (hand.origin - elbow.origin).normalized()
		var fingers: Vector3 = (hand.basis * pose.rig.finger_dir[side]).normalized()
		var seen: Vector3 = (pose.hands.view.call() as Transform3D).basis.inverse() * (skeleton.global_basis * way).normalized()
		if pose.hands.item != null and side == RigMeasure.RIGHT:
			var palm_bone: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("palm.R"))
			var sits: HandGrip = pose.hands.grip.hand_grip(side)
			var contact: Vector3 = pose.hands.item.global_transform * sits.contact
			out += "off %s mm  " % (palm_bone.basis.orthonormalized().inverse() * (contact - palm_bone.origin) * 1000.0).snapped(Vector3.ONE * 0.1)
		out += "%s bend %3.0f  forearm %s  " % ["R" if side == RigMeasure.RIGHT else "L", rad_to_deg(way.angle_to(fingers)), seen.snapped(Vector3.ONE * 0.01)]
	return out


func _shot() -> Image:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _build_stage() -> void:
	var sky: WorldEnvironment = WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color(0.25, 0.3, 0.38)
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.6, 0.6, 0.62)
	add_child(sky)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	sun.light_energy = 0.7
	add_child(sun)
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(20.0, 1.0, 20.0)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	add_child(ground)
