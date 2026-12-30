extends Node3D
## The joint of the hand and the forearm of every hero: in the owner's view, close up from outside in the same moment, and
## bent as far as a wrist goes; or every wrist angle of the game in numbers. Not shipped.
## godot --path . --resolution 960x540 res://tools/capture_wrist.tscn -- OUT_DIR look [hero 0..3 ...]
## ... -- OUT_DIR bends [hero 0..5 ...]      (4 Arman, 5 the cashier)
## godot --headless --fixed-fps 60 ... -- OUT_DIR measure [hero 0..3 ...]

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const MODELS: Array[String] = [
	"res://assets/models/characters/timur_skater/timur_skater.glb", "res://assets/models/characters/p2/char_p2.glb",
	"res://assets/models/characters/p3/char_p3.glb", "res://assets/models/characters/p4/char_p4.glb",
	"res://assets/models/characters/p5/char_p5.glb", "res://assets/models/characters/cashier/char_cashier.glb",
]
const CELL: Vector2i = Vector2i(480, 270)
const R: int = RigMeasure.RIGHT
const L: int = RigMeasure.LEFT
## Name, item in the right hand, light in the left one, look pitch, gesture and where to, the wrist to look at.
const STATES: Array[Array] = [
	["torch", "", &"flashlight", -0.1, &"", Vector3.INF, L], ["phone", "", &"phone", -0.1, &"", Vector3.INF, L],
	["bar", "chocolate", &"", -0.1, &"", Vector3.INF, R], ["bottle", "bottle", &"", -0.1, &"", Vector3.INF, R],
	["both", "chocolate", &"flashlight", -0.45, &"", Vector3.INF, R], ["reach", "", &"", -0.3, &"interact", Vector3(0.1, 1.25, -0.7), R],
	["down", "", &"", -0.8, &"take", Vector3(0.1, 0.45, -0.6), R], ["bars", "", &"", -0.5, &"bike", Vector3.INF, R],
]
## Towards the palm, towards the thumb, rolled (degrees).
const BENDS: Array[Vector3] = [
	Vector3.ZERO, Vector3(60.0, 0.0, 0.0), Vector3(-60.0, 0.0, 0.0), Vector3(0.0, 20.0, 0.0), Vector3(0.0, -30.0, 0.0),
	Vector3(0.0, 0.0, 60.0), Vector3(0.0, 0.0, -60.0), Vector3(-45.0, 15.0, 45.0),
]
## The pitches of the look at which each hold is measured.
const PITCHES: Array[float] = [-1.1, -0.5, 0.0, 0.6]
const RIDES: Array[Vehicle.Kind] = [Vehicle.Kind.BIKE, Vehicle.Kind.CAR]
const GESTURES: Array[Array] = [
	[&"interact", Vector3(0.1, 1.3, -0.7), -0.2], [&"take", Vector3(0.0, 1.0, -0.8), -0.5], [&"take", Vector3(0.1, 0.05, -0.7), -1.0],
	[&"take", Vector3(0.3, 1.7, -0.6), 0.4], [&"work", Vector3(0.0, 1.0, -0.75), -0.5], [&"throw", Vector3.INF, 0.0], [&"climb", Vector3(0.0, 1.2, -0.5), 0.0],
]

var _camera: Camera3D = Camera3D.new()
var _worst: Dictionary[String, Array] = {}


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_build_stage()
	_camera.fov = 30.0
	_camera.near = 0.01
	add_child(_camera)
	var heroes: PackedStringArray = args.slice(2)
	if heroes.is_empty():
		heroes = PackedStringArray(["0", "1", "2", "3"])
	for hero: String in heroes:
		match args[1]:
			"look":
				await _look(int(hero), "%s/look_%s.png" % [args[0], hero])
			"bends":
				await _bends(int(hero), "%s/bends_%s.png" % [args[0], hero])
			"measure":
				_clips(int(hero))
				if int(hero) < 4:
					await _measure(int(hero))
	get_tree().quit()


func _hero(character: int) -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	player.character = character
	add_child(player)
	return player


func _pose_of(player: Player) -> InteractionPose:
	return (player.get_node(^"%Animator") as CharacterAnimator).pose_modifier()


## Puts an item in the right hand, as the inventory does.
func _give(item_name: String) -> WorldItem:
	var item: WorldItem = ITEM.instantiate() as WorldItem
	item.data = load("res://game/items/data/%s.tres" % item_name) as ItemData
	item.name = "Held"
	add_child(item)
	item._apply_held(1)
	return item


func _light(player: Player, kind: StringName) -> void:
	player.pocket_light.read(kind == ItemCatalog.PHONE)
	if kind != ItemCatalog.PHONE:
		player.pocket_light.shine(PocketLight.Kind.NONE)
	var torch: Flashlight = player.get_node(^"%Flashlight") as Flashlight
	torch.set_on(kind == ItemCatalog.FLASHLIGHT)
	if kind == &"":
		torch.stow()


## Out of the hand first, then gone.
func _take_away(item: WorldItem) -> void:
	item.state = WorldItem.State.CONSUMED
	await _wait(0.4)
	remove_child(item)
	item.free()


# ------------------------------------------------------------------ pictures
func _look(character: int, path: String) -> void:
	var sheet: Image = Image.create_empty(CELL.x * 4, CELL.y * STATES.size(), false, Image.FORMAT_RGB8)
	for row: int in STATES.size():
		var state: Array = STATES[row]
		var player: Player = _hero(character)
		var ride: Vehicle = null
		if state[4] == &"bike":
			ride = Vehicle.create(Vehicle.Kind.BIKE)
			add_child(ride)
			ride.occupants[0] = 1
			player.board(ride, 0)
			await _wait(1.2)
		await _wait(0.3)
		player.set_pitch(state[3])
		_light(player, state[2])
		var item: WorldItem = _give(state[1]) if state[1] != "" else null
		await _wait(1.0)
		var own: Camera3D = get_viewport().get_camera_3d()
		var side: int = state[6]
		for view: int in 4:
			if state[4] != &"" and ride == null:
				own.make_current()
				(player.get_node(^"Sync") as PlayerSync).gesture(state[4], state[5])
				await _wait(0.3)
			var pose: InteractionPose = _pose_of(player)
			if view > 0:
				await pose.get_skeleton().skeleton_updated
				_stand(pose, side, view)
				_camera.make_current()
			_put(sheet, await _shot(), view, row)
			if view > 0:
				own.make_current()
			if state[4] != &"" and ride == null:
				await _wait(0.9)
		print(character, " ", state[0], " ", await _bend_text(_pose_of(player)))
		for node: Node in [item, player, ride]:
			if node != null:
				remove_child(node)
				node.free()
	sheet.save_png(path)


## The camera beside the wrist: from the thumb's side, from the back of the hand, from the palm.
func _stand(pose: InteractionPose, side: int, view: int) -> void:
	var skeleton: Skeleton3D = pose.get_skeleton()
	var hand: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(pose.rig.hand[side])
	var elbow: Vector3 = (skeleton.global_transform * skeleton.get_bone_global_pose(pose.rig.forearm[side])).origin
	var way: Vector3 = (hand.origin - elbow).normalized()
	var back: Vector3 = -(hand.basis * pose.rig.palm_normal[side])
	var thumb: Vector3 = hand.basis * pose.rig.thumb_side[side]
	var from: Vector3 = [Vector3.ZERO, thumb, back, -back][view]
	from = (from - way * from.dot(way)).normalized()
	_camera.look_at_from_position(hand.origin + from * 0.62, hand.origin, Vector3.UP if absf(from.y) < 0.9 else way)
	_camera.reset_physics_interpolation()


## Every bend put on the bare model's right wrist, from the thumb's side and the back.
func _bends(character: int, path: String) -> void:
	var model: Node3D = (load(MODELS[character]) as PackedScene).instantiate() as Node3D
	add_child(model)
	HumanRig.prepare(model)
	PsxMaterial.apply_to(model)
	for node: Node in model.find_children("*", "AnimationPlayer", true, false):
		(node as AnimationPlayer).stop()
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var rig: RigMeasure = RigMeasure.from_skeleton(skeleton)
	var sheet: Image = Image.create_empty(CELL.x * 4, CELL.y * 4, false, Image.FORMAT_RGB8)
	for i: int in BENDS.size():
		skeleton.reset_bone_poses()
		var upper: int = rig.upper_arm[R]
		var arm: Transform3D = skeleton.get_bone_global_rest(upper)
		var out: Vector3 = rig.to_skeleton(Vector3(1.0, 0.0, 0.0))
		skeleton.set_bone_global_pose(upper, Transform3D(Basis(Quaternion((skeleton.get_bone_global_rest(rig.hand[R]).origin - arm.origin).normalized(), out)) * arm.basis, arm.origin))
		var turned: Quaternion = rig.hand_rest[R]
		var bend: Vector3 = BENDS[i] * (PI / 180.0)
		turned *= Quaternion(rig.finger_dir[R].cross(rig.palm_normal[R]).normalized(), bend.x)
		turned *= Quaternion(rig.finger_dir[R].cross(rig.thumb_side[R]).normalized(), bend.y)
		skeleton.set_bone_pose_rotation(rig.hand[R], Quaternion(rig.wrist_vec[R].normalized(), bend.z) * turned)
		if rig.has_method(&"share_roll"):
			rig.call(&"share_roll", skeleton, R)
		var elbow: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(rig.forearm[R])
		var rest: Basis = elbow.basis * Basis(rig.hand_rest[R])
		var wrist: Vector3 = elbow * rig.wrist_vec[R]
		var way: Vector3 = (wrist - elbow.origin).normalized()
		for view: int in 2:
			var from: Vector3 = rest * (rig.thumb_side[R] if view == 0 else -rig.palm_normal[R])
			from = (from - way * from.dot(way)).normalized()
			_camera.look_at_from_position(wrist + from * 0.75, wrist, from.cross(way))
			_camera.make_current()
			_put(sheet, await _shot(), i % 2 * 2 + view, i / 2)
	sheet.save_png(path)
	model.free()


# ------------------------------------------------------------------ numbers
func _measure(character: int) -> void:
	_worst.clear()
	var player: Player = _hero(character)
	await _wait(0.5)
	for mate: bool in [false, true]:
		var animator: CharacterAnimator = player.get_node(^"%Animator") as CharacterAnimator
		(animator.get(&"_driver") as InteractionDriver).is_own = not mate
		for kind: StringName in [&"flashlight", &"phone"]:
			_light(player, kind)
			for pitch: float in PITCHES:
				player.set_pitch(pitch)
				await _wait(0.6)
				await _note("%s%s" % [kind, " mate" if mate else ""], player)
		_light(player, &"")
		for file: String in DirAccess.get_files_at("res://game/items/data"):
			var item: WorldItem = _give(file.get_basename())
			for pitch: float in PITCHES:
				player.set_pitch(pitch)
				await _wait(0.6)
				await _note("%s%s" % [file.get_basename(), " mate" if mate else ""], player)
			await _take_away(item)
		for gesture: Array in GESTURES:
			player.set_pitch(gesture[2])
			await _wait(0.6)
			(player.get_node(^"Sync") as PlayerSync).gesture(gesture[0], gesture[1])
			for step: int in 12:
				await _wait(0.05)
				await _note("%s %s%s" % [gesture[0], gesture[1], " mate" if mate else ""], player)
			await _wait(0.8)
	player.free()
	for kind: Vehicle.Kind in RIDES:
		var ride: Vehicle = Vehicle.create(kind)
		add_child(ride)
		var rider: Player = _hero(character)
		ride.occupants[0] = 1
		rider.board(ride, 0)
		await _wait(1.5)
		for lit: StringName in [&"", &"flashlight"]:
			_light(rider, lit)
			await _wait(0.8)
			await _note("ride %d %s" % [kind, lit], rider)
		remove_child(rider)
		rider.free()
		remove_child(ride)
		ride.free()
	var names: Array = _worst.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return float(_worst[a][0]) > float(_worst[b][0]))
	print("HERO %d, worst holds and gestures (over the limits first):" % character)
	for i: int in mini(26, names.size()):
		print("  %-44s %s" % [names[i], _worst[names[i]][1]])
	var most: Vector3 = Vector3.ZERO
	var least: Vector3 = Vector3.ZERO
	for title: String in _worst:
		most = most.max(_worst[title][2])
		least = least.min(_worst[title][3])
	print("HERO %d range: palm %.0f..%.0f  thumb %.0f..%.0f  roll %.0f..%.0f" % [character, least.x, most.x, least.y, most.y, least.z, most.z])


func _note(title: String, player: Player) -> void:
	var pose: InteractionPose = _pose_of(player)
	var skeleton: Skeleton3D = pose.get_skeleton()
	await skeleton.skeleton_updated
	for side: int in 2:
		var turned: bool = pose.hands != null and pose.hands.oriented[side] > 0.9 or pose.targets.hand_weight[side] * pose.targets.arm_weight[side] > 0.5
		if not turned:
			continue
		var bend: Vector3 = pose.rig.wrist_bend(skeleton, side) * (180.0 / PI)
		var key: String = title + (" L" if side == L else " R")
		var how: float = maxf(absf(bend.x), absf(bend.y) * 2.0)
		var line: Array = _worst.get(key, [-1.0, "", bend, bend])
		line[2] = (line[2] as Vector3).max(bend)
		line[3] = (line[3] as Vector3).min(bend)
		if how > float(line[0]):
			line[0] = how
			line[1] = "palm %4.0f thumb %4.0f roll %4.0f  look %.1f" % [bend.x, bend.y, bend.z, player.get_pitch()]
		_worst[key] = line
	await get_tree().process_frame


## The wrists of the drawn clips.
func _clips(character: int) -> void:
	var model: Node3D = (load(MODELS[character]) as PackedScene).instantiate() as Node3D
	add_child(model)
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var player: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var rig: RigMeasure = RigMeasure.from_skeleton(skeleton)
	for clip: StringName in player.get_animation_list():
		var most: Vector3 = Vector3.ZERO
		var least: Vector3 = Vector3.ZERO
		var seconds: float = player.get_animation(clip).length
		player.play(clip)
		for step: int in 24:
			player.seek(seconds * step / 24.0, true)
			for side: int in 2:
				var bend: Vector3 = rig.wrist_bend(skeleton, side) * (180.0 / PI)
				most = most.max(bend)
				least = least.min(bend)
		if most.x > 45.0 or least.x < -45.0 or most.y > 18.0 or least.y < -28.0:
			print("CLIP %d %-18s palm %.0f..%.0f  thumb %.0f..%.0f  roll %.0f..%.0f" % [character, clip, least.x, most.x, least.y, most.y, least.z, most.z])
	model.free()


func _bend_text(pose: InteractionPose) -> String:
	var skeleton: Skeleton3D = pose.get_skeleton()
	await skeleton.skeleton_updated
	var out: String = ""
	for side: int in 2:
		var twist: Quaternion = skeleton.get_bone_pose_rotation(pose.rig.forearm_twist[side]) if pose.rig.forearm_twist[side] >= 0 else Quaternion.IDENTITY
		out += "%s %s, forearm rolled %.0f  " % [
			"L" if side == L else "R", (pose.rig.wrist_bend(skeleton, side) * (180.0 / PI)).round(),
			rad_to_deg(InteractionPose.twist_about(twist, pose.rig.wrist_vec[side].normalized())),
		]
	# Nothing may be freed from inside the skeleton's own signal.
	await get_tree().process_frame
	return out


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _put(sheet: Image, shot: Image, column: int, row: int) -> void:
	shot.convert(Image.FORMAT_RGB8)
	shot.resize(CELL.x, CELL.y, Image.INTERPOLATE_NEAREST)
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
