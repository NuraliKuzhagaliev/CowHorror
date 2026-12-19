extends Node3D
## The bare hands, close up: every model's right hand resting, straight, half closed and in a fist, from the back, the
## palm and the thumb's side. godot --path . --resolution 960x540 res://tools/capture_hands.tscn -- OUT_PREFIX MODEL.glb...
## Or every baked grip, the thing in the hand, from three sides: ... -- OUT_PREFIX grips [bottle flashlight ...]

const POSES: Dictionary[String, Array] = {
	"rest": [], "straight": [0.0, 0.0, 0.0], "half": [40.0, 50.0, 30.0], "fist": [80.0, 95.0, 60.0],
}
const DIGITS: Array[String] = ["index", "middle", "ring", "little"]


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.25, 0.3, 0.38)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.55, 0.57, 0.62)
	add_child(world)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 35.0, 0.0)
	sun.light_energy = 0.9
	add_child(sun)
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 0.26
	camera.near = 0.01
	add_child(camera)
	if args[1] == "grips":
		await _grips(camera, args[0], args.slice(2))
		get_tree().quit()
		return
	for file: String in args.slice(1):
		var model: Node3D = _load(file)
		add_child(model)
		HumanRig.prepare(model)
		PsxMaterial.apply_to(model)
		var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var views: Array[Image] = []
		for pose: String in POSES:
			skeleton.reset_bone_poses()
			if not POSES[pose].is_empty():
				_bend(skeleton, POSES[pose])
			var palm: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("palm.R"))
			for way: Vector3 in [-palm.basis.z, palm.basis.z, palm.basis.x * (1.0 if palm.basis.x.dot(_thumb(skeleton) - palm.origin) > 0.0 else -1.0)]:
				camera.look_at_from_position(palm.origin + palm.basis.y * 0.02 + way * 0.16, palm.origin + palm.basis.y * 0.02, palm.basis.y)
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var shot: Image = get_viewport().get_texture().get_image()
				views.append(shot.get_region(Rect2i(shot.get_width() / 2 - 240, shot.get_height() / 2 - 240, 480, 480)))
		var sheet: Image = Image.create_empty(480 * 6, 480 * 2, false, views[0].get_format())
		for i: int in views.size():
			sheet.blit_rect(views[i], Rect2i(0, 0, 480, 480), Vector2i(i % 6 * 480, i / 6 * 480))
		sheet.save_png("%s%s.png" % [args[0], file.get_file().get_basename()])
		model.free()
	get_tree().quit()


func _thumb(skeleton: Skeleton3D) -> Vector3:
	return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("thumb3.R")).origin


func _load(file: String) -> Node3D:
	if file.begins_with("res://"):
		return (load(file) as PackedScene).instantiate() as Node3D
	var document: GLTFDocument = GLTFDocument.new()
	var state: GLTFState = GLTFState.new()
	document.append_from_file(file, state)
	return document.generate_scene(state) as Node3D


## Straight fingers are the rest pose less its own bend (HandRig.REST); the angles close them from there.
func _bend(skeleton: Skeleton3D, degrees: Array) -> void:
	for digit: String in DIGITS:
		for joint: int in 3:
			_turn_joint(skeleton, digit, joint, degrees[joint])
	for joint: int in 3:
		_turn_joint(skeleton, "thumb", joint, [0.0, 20.0, 30.0][joint] * (1.0 if degrees[0] > 0.0 else 0.0))


func _turn_joint(skeleton: Skeleton3D, digit: String, joint: int, angle: float) -> void:
	var bone: int = skeleton.find_bone("%s%d.R" % [digit, joint + 1])
	var rest: Quaternion = skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(bone, rest * Quaternion(Vector3.RIGHT, deg_to_rad(angle - HandRig.REST[StringName(digit)][joint])))


## Each thing of the grip book (or only those named) in the right hand, from the thumb's side, the fingertips and the back.
func _grips(camera: Camera3D, prefix: String, only: PackedStringArray) -> void:
	var model: Node3D = _load("res://assets/models/characters/p2/char_p2.glb")
	add_child(model)
	HumanRig.prepare(model)
	PsxMaterial.apply_to(model)
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for node: Node in model.find_children("*_head", "MeshInstance3D", true, false):
		(node as MeshInstance3D).hide()
	var rig: RigMeasure = RigMeasure.from_skeleton(skeleton)
	# Everything but the arm out of the picture: the arm straight out to the side.
	var upper: int = skeleton.find_bone("upper_arm.R")
	var cells: Array[Image] = []
	var names: PackedStringArray = PackedStringArray()
	for key: StringName in HandGrip.BOOK.grips:
		var thing: String = String(key).get_slice("/", 0)
		if not String(key).ends_with("/r") or (not only.is_empty() and not only.has(thing)):
			continue
		skeleton.reset_bone_poses()
		var arm: Transform3D = skeleton.get_bone_global_rest(upper)
		skeleton.set_bone_global_pose(upper, Transform3D(Basis(Quaternion(arm.basis.y, Vector3.LEFT)) * arm.basis, arm.origin))
		var grip: HandGrip = HandGrip.of(StringName(thing), RigMeasure.RIGHT)
		rig.digits[RigMeasure.RIGHT].apply(skeleton, grip.shape)
		var turned: Basis = rig.hand_basis(RigMeasure.RIGHT, grip.normal, grip.thumb)
		var on_thing: Transform3D = Transform3D(turned, grip.contact - turned * rig.palm_in_hand[RigMeasure.RIGHT])
		var held: Node3D = _thing(thing)
		add_child(held)
		PsxMaterial.apply_to(held)
		var hand: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(rig.hand[RigMeasure.RIGHT])
		held.global_transform = hand.orthonormalized() * on_thing.affine_inverse()
		var palm: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("palm.R"))
		var side: Vector3 = hand.basis * rig.thumb_side[RigMeasure.RIGHT]
		var aim: Vector3 = palm.origin + palm.basis.y * 0.01 + palm.basis.z * 0.02
		for way: Vector3 in [side + palm.basis.z * 0.3, palm.basis.z + palm.basis.y * 0.3 + side * 0.25, -palm.basis.z + side * 0.5]:
			camera.size = 0.24
			camera.look_at_from_position(aim + way.normalized() * 0.3, aim, palm.basis.y)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var shot: Image = get_viewport().get_texture().get_image()
			cells.append(shot.get_region(Rect2i(shot.get_width() / 2 - 240, shot.get_height() / 2 - 240, 480, 480)))
		names.append(thing)
		held.free()
	const ACROSS: int = 4
	const PAGE: int = 16
	for page: int in ceili(float(names.size()) / PAGE):
		var sheet: Image = Image.create_empty(240 * 3 * ACROSS, 240 * 4, false, cells[0].get_format())
		for i: int in mini(PAGE, names.size() - page * PAGE):
			for view: int in 3:
				var cell: Image = cells[(page * PAGE + i) * 3 + view]
				cell.resize(240, 240, Image.INTERPOLATE_BILINEAR)
				sheet.blit_rect(cell, Rect2i(0, 0, 240, 240), Vector2i((i % ACROSS * 3 + view) * 240, i / ACROSS * 240))
		sheet.save_png("%sgrips_%d.png" % [prefix, page])
		print("page ", page, ": ", names.slice(page * PAGE, page * PAGE + PAGE))


## The thing a grip belongs to, in the space it was baked in.
func _thing(thing: String) -> Node3D:
	var path: String = "res://game/items/data/%s.tres" % thing
	if ResourceLoader.exists(path):
		var data: ItemData = load(path) as ItemData
		var box: Node3D = Node3D.new()
		var look: Node3D = data.model.instantiate() as Node3D
		look.position.y = data.model_lift()
		box.add_child(look)
		return box
	if thing == String(RideMarkers.BAR):
		var bike: Node3D = Vehicle.BIKE_MODEL.instantiate() as Node3D
		RideMarkers.add_bike(bike)
		var front: Node3D = bike.find_child("Front", true, false) as Node3D
		front.get_parent().remove_child(front)
		bike.free()
		var holder: Node3D = Node3D.new()
		holder.add_child(front)
		front.transform = (front.get_node(NodePath(RideMarkers.GRIP_RIGHT)) as Node3D).transform.affine_inverse()
		return holder
	if thing == String(RideMarkers.RIM):
		var rim: MeshInstance3D = MeshInstance3D.new()
		var tool: SurfaceTool = SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		DoorHandle.add_bar(tool, Vector3.DOWN * 0.09, Vector3.UP * 0.09, 0.015)
		tool.generate_normals()
		rim.mesh = tool.commit()
		return rim
	return DoorHandle.make(DoorHandle.Kind.LEVER if thing == String(DoorHandle.LEVEL_BAR) else DoorHandle.Kind.PULL)
