extends Node3D
## The hands on the handlebars (or the steering wheel) close up: the owner's view, then each hand from outside, from
## above and from ahead, for each character, with the bend of each wrist in numbers. Not shipped.
## godot --path . --resolution 960x540 res://tools/capture_rides.tscn -- OUT.png bike|car|truck [character ...]

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const CELL: Vector2i = Vector2i(400, 225)
## Where a camera stands from a hand (metres; x is outwards from the middle of the body).
const VIEWS: Array[Vector3] = [Vector3(0.75, 0.15, 0.1), Vector3(0.2, 0.8, 0.15), Vector3(0.25, 0.2, -0.75)]


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_build_stage()
	var kind: Vehicle.Kind = Vehicle.Kind.BIKE if args[1] == "bike" else Vehicle.Kind.CAR
	var characters: PackedStringArray = args.slice(2) if args.size() > 2 else PackedStringArray(["0", "1", "2", "3"])
	var sheet: Image = Image.create_empty(CELL.x * (1 + VIEWS.size()), CELL.y * 2 * characters.size(), false, Image.FORMAT_RGB8)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 30.0
	add_child(camera)
	for row: int in characters.size():
		var branch: Node3D = Node3D.new()
		add_child(branch)
		var ride: Vehicle = _truck(branch) if args[1] == "truck" else Vehicle.create(kind)
		if ride.get_parent() == null:
			branch.add_child(ride)
		var player: Player = PLAYER.instantiate() as Player
		player.name = "1"
		player.character = int(characters[row])
		branch.add_child(player)
		ride.occupants[0] = 1
		player.board(ride, 0)
		await get_tree().create_timer(1.4).timeout
		player.set_pitch(-0.5)
		await get_tree().create_timer(0.3).timeout
		var own: Camera3D = get_viewport().get_camera_3d()
		_put(sheet, await _shot(), 0, row * 2)
		_bare(ride)
		var pose: InteractionPose = (player.get_node(^"%Animator") as CharacterAnimator).pose_modifier()
		for side: int in 2:
			print("character ", characters[row], " ", HandGrip.SIDE_TAGS[side], await _wrist(pose, side))
			var skeleton: Skeleton3D = pose.get_skeleton()
			var shown: Transform3D = RigMeasure.shown(skeleton)
			var palm: Vector3 = shown * pose.rig.to_skeleton(pose.hand_position[side])
			var outwards: float = 1.0 if side == RigMeasure.RIGHT else -1.0
			for view: int in VIEWS.size():
				var from: Vector3 = VIEWS[view]
				camera.global_position = palm + ride.global_basis * Vector3(from.x * outwards, from.y, from.z)
				camera.look_at(palm)
				camera.make_current()
				camera.reset_physics_interpolation()
				_put(sheet, await _shot(), view + 1, row * 2 + side)
		own.make_current()
		remove_child(branch)
		branch.free()
	sheet.save_png(args[0])
	get_tree().quit()


## The farm's truck, its tarp off.
func _truck(branch: Node3D) -> Vehicle:
	var farm: Node3D = FarmsteadKit.MODEL.instantiate() as Node3D
	var pickup: FarmPickup = FarmPickup.create(branch, FarmsteadKit.take(farm, "vehicle_pickup_placeholder"), StandardMaterial3D.new())
	farm.free()
	(pickup.get(&"_tarp") as Node3D).hide()
	pickup.vehicle.transform = Transform3D.IDENTITY
	return pickup.vehicle


## Takes a car's body away round the steering wheel, to see the hands from outside.
func _bare(ride: Vehicle) -> void:
	if ride.kind == Vehicle.Kind.BIKE:
		return
	var wheel: Node3D = RideMarkers.find(ride, RideMarkers.WHEEL)
	for node: Node in ride.find_children("*", "MeshInstance3D", true, false):
		if not wheel.is_ancestor_of(node) and node.find_parent("Skeleton3D") == null:
			(node as MeshInstance3D).transparency = 1.0


func _wrist(pose: InteractionPose, side: int) -> String:
	var skeleton: Skeleton3D = pose.get_skeleton()
	await skeleton.skeleton_updated
	var elbow: Vector3 = skeleton.get_bone_global_pose(pose.rig.forearm[side]).origin
	var hand: Transform3D = skeleton.get_bone_global_pose(pose.rig.hand[side])
	var way: Vector3 = (hand.origin - elbow).normalized()
	var fingers: Vector3 = (hand.basis * pose.rig.finger_dir[side]).normalized()
	var palm: Vector3 = (hand.basis * pose.rig.palm_normal[side]).normalized()
	return "  bend %3.0f  forearm %s  fingers %s  palm %s" % [
		rad_to_deg(way.angle_to(fingers)), _seen(skeleton, way), _seen(skeleton, fingers), _seen(skeleton, palm)]


func _seen(skeleton: Skeleton3D, way: Vector3) -> Vector3:
	return (skeleton.global_basis * way).normalized().snapped(Vector3.ONE * 0.01)


func _put(sheet: Image, shot: Image, column: int, row: int) -> void:
	shot.convert(Image.FORMAT_RGB8)
	shot.resize(CELL.x, CELL.y, Image.INTERPOLATE_BILINEAR)
	sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, CELL), Vector2i(column, row) * CELL)


func _shot() -> Image:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _build_stage() -> void:
	var sky: WorldEnvironment = WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color(0.45, 0.5, 0.58)
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.75, 0.75, 0.77)
	add_child(sky)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	sun.light_energy = 0.7
	add_child(sun)
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(40.0, 1.0, 40.0)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	add_child(ground)
