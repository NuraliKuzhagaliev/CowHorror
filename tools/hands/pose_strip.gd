extends Node3D
## Bodies whose arms do something for a while, in numbers and as filmstrips: Arman filming, walking his bike, running and
## riding, each character walking a bike as the others see it, the long hair of the fourth on foot and on a bike, and the
## dog running beside that bike. Not shipped.
##   godot --path . --headless --fixed-fps 60 res://tools/hands/pose_strip.tscn -- [case ...]            numbers only
##   godot --path . --fixed-fps 60 --resolution 960x540 res://tools/hands/pose_strip.tscn -- out=DIR [case ...]
## A case is given by the start of its name; without any all of them run. `zoom=2` brings the camera nearer.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const PoseWatch: GDScript = preload("res://tests/pose_watch.gd")
const DT: float = 1.0 / 60.0
const SECONDS: float = 4.0
const WARM_UP: int = 50
const CELL: Vector2i = Vector2i(320, 240)
const COLUMNS: int = 6
const VIEWS: Dictionary[String, Vector3] = {
	"side": Vector3(2.7, 0.5, -0.2), "front": Vector3(0.5, 0.5, -2.8), "behind": Vector3(-0.6, 0.6, 2.8),
}
const ARMAN: Array[String] = ["film_stand", "film_round", "film_crowd", "film_walk", "film_turn", "film_run", "push_walk", "push_turn", "ride"]
const PUSH: Array[String] = ["stand", "walk", "turn", "walkturn", "uphill", "look"]
const HAIR: Array[String] = ["idle", "walk", "run", "spin", "ride_stand", "ride_slow", "ride_fast", "ride_brake", "ride_turn"]
const DOG: Array[String] = ["ride", "run", "walk"]
const OWN_PITCHES: Array[float] = [0.0, -0.5, -1.0]
const SLOPE: float = deg_to_rad(9.0)

var _out: String = ""
var _zoom: float = 1.0
var _camera: Camera3D
var _sheet: Image
var _guests: Array[Player] = []
var _time: float = 0.0
## Through the eyes of the one who pushes: a row of pictures for each of these looks (radians down).
var _own: bool = false
var _row: int = 0
## The camera looks at this place of the body's space instead of its chest.
var _aim: Vector3 = Vector3.ZERO


func _ready() -> void:
	var wanted: PackedStringArray = []
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out = arg.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(_out)
		elif arg.begins_with("zoom="):
			_zoom = maxf(arg.trim_prefix("zoom=").to_float(), 0.5)
		else:
			wanted.append(arg)
	_build_stage()
	for motion: String in ARMAN:
		if _is_wanted("arman_" + motion, wanted):
			await _arman(motion)
	for who: int in 4:
		for motion: String in PUSH:
			for on: int in [1, -1]:
				var title: String = "%s_push_%s_%s" % [PlayerRegistry.CHARACTERS[who].trim_prefix("CHAR_").to_lower(), motion, "right" if on > 0 else "left"]
				if _is_wanted(title, wanted):
					await _push(title, who, motion, on)
	for who: int in 4:
		for motion: String in ["walk", "turn"] as Array[String]:
			var title: String = "own_%s_push_%s" % [PlayerRegistry.CHARACTERS[who].trim_prefix("CHAR_").to_lower(), motion]
			if _is_wanted(title, wanted):
				_own = true
				await _push(title, who, motion, 1)
				_own = false
				_camera.make_current()
	for motion: String in HAIR:
		if _is_wanted("hair_" + motion, wanted):
			await _hair("hair_" + motion, motion, false)
	for motion: String in DOG:
		if _is_wanted("dog_" + motion, wanted):
			await _hair("dog_" + motion, {"ride": "ride_fast"}.get(motion, motion) as String, true)
	get_tree().quit()


static func _is_wanted(title: String, wanted: PackedStringArray) -> bool:
	return wanted.is_empty() or Array(wanted).any(func(start: String) -> bool: return title.begins_with(start))


func _arman(motion: String) -> void:
	var friend: RoadFriend = RoadFriend.new()
	add_child(friend)
	var camcorder: ArmanCamcorder = ArmanCamcorder.new()
	add_child(camcorder)
	friend.carry_camera(camcorder)
	friend.set_physics_process(false)
	if motion.begins_with("film"):
		friend.is_riding = false
		friend.dismount(Transform3D(Basis.IDENTITY, Vector3(0.0, -20.0, 0.0)))
		friend.film(true)
	elif motion.begins_with("push"):
		friend.walk_bike(true)
		friend.film(true)
	else:
		friend.film(true)
	if motion.begins_with("film"):
		for index: int in (4 if motion == "film_crowd" else 1):
			_guests.append(_dummy("%d" % (index + 11)))
	var pose: InteractionPose = friend.get(&"_pose") as InteractionPose
	var step: Callable = func(at: float) -> void: _move_arman(friend, motion, at)
	await _run("arman_" + motion, friend, pose, step)
	for guest: Player in _guests:
		guest.free()
	_guests.clear()
	camcorder.free()
	friend.free()


func _move_arman(friend: RoadFriend, motion: String, at: float) -> void:
	var speed: float = {"film_walk": 2.4, "film_run": 4.8, "push_walk": 1.8, "push_turn": 1.8, "ride": 6.0}.get(motion, 0.0)
	if motion in ["film_turn", "push_turn"]:
		friend.rotation.y = at * 1.2
	friend.position += -friend.basis.z * speed * DT
	for index: int in _guests.size():
		# One walks right round him; a crowd stands on all sides of him and passes behind him, now this one nearer, now that.
		var angle: float = at * TAU / 4.0 if motion != "film_crowd" else PI * 0.5 * index + sin(at * 1.7 + index) * 0.5
		var far: float = 3.0 + (0.8 * sin(at * 2.6 + index * 2.0) if motion == "film_crowd" else 0.0)
		_guests[index].global_position = friend.global_position + Vector3(sin(angle), 0.0, -cos(angle)) * far


func _dummy(title: String) -> Player:
	var guest: Player = PLAYER.instantiate() as Player
	guest.name = title
	add_child(guest)
	guest.set_physics_process(false)
	(guest.get_node(^"Sync") as PlayerSync).set_physics_process(false)
	guest.visible = false
	return guest


func _push(title: String, who: int, motion: String, on: int) -> void:
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	add_child(bike)
	bike.set_physics_process(false)
	var player: Player = PLAYER.instantiate() as Player
	player.character = who
	player.name = "1" if _own else "2"
	add_child(player)
	player.set_physics_process(false)
	(player.get_node(^"Sync") as PlayerSync).set_physics_process(false)
	(player.get_node(^"%NameTag") as Label3D).visible = false
	var push: BikePush = bike.get_node(BikePush.NODE_NAME) as BikePush
	push.set_physics_process(false)
	push.side = on
	if _own:
		push.pusher = 1
	bike.limb.steer_limit = BikePush.STEER
	var animator: CharacterAnimator = player.get_node(^"%Animator") as CharacterAnimator
	animator.pushed = bike
	animator.pushed_side = on
	var step: Callable = func(at: float) -> void: _move_pusher(player, push, animator, motion, at)
	await _run(title, player, animator.pose_modifier(), step)
	bike.free()
	player.free()


func _move_pusher(player: Player, push: BikePush, animator: CharacterAnimator, motion: String, at: float) -> void:
	var speed: float = 3.0 if motion in ["walk", "walkturn", "uphill"] else 0.0
	match motion:
		"turn":
			# Quick looks from side to side, standing.
			player.rotation.y = sin(at * 2.0) * 1.6
		"walkturn":
			player.rotation.y = at * 1.0
	var pitch: float = sin(at * 2.0) * 0.8 if motion == "look" else 0.0
	if _own:
		pitch = OWN_PITCHES[_row]
		player.set(&"_pitch", pitch)
	var velocity: Vector3 = -player.basis.z * speed
	if motion == "uphill":
		velocity.y = tan(SLOPE) * speed
	player.global_position += velocity * DT
	push.place(player)
	push.bike.speed = speed
	animator.update(velocity, false, player.rotation.y, pitch, DT)


## Kira on foot or on a bike, and the fed dog with her if `with_dog`.
func _hair(title: String, motion: String, with_dog: bool) -> void:
	var player: Player = PLAYER.instantiate() as Player
	player.character = 3
	player.name = "2"
	add_child(player)
	player.set_physics_process(false)
	(player.get_node(^"Sync") as PlayerSync).set_physics_process(false)
	(player.get_node(^"%NameTag") as Label3D).visible = false
	var animator: CharacterAnimator = player.get_node(^"%Animator") as CharacterAnimator
	var bike: Vehicle = null
	if motion.begins_with("ride"):
		bike = Vehicle.create(Vehicle.Kind.BIKE)
		add_child(bike)
		bike.set_physics_process(false)
		bike.occupants[0] = 2
		animator.ride = bike
		animator.ride_seat = 0
		animator.ride_peer = 2
		animator.seated = true
	var dog: StrayDog = null
	if with_dog:
		dog = StrayDog.join(self, Vector3(1.0, 0.0, 2.5), PI)
		dog._apply_state(StrayDog.State.FOLLOWING, Vector3(1.0, 0.0, 2.5), PI)
		_aim = Vector3(0.0, -0.4, 0.6)
	var hair: HairSway = player.find_children("HairSway", "HairSway", true, false)[0] as HairSway
	var seen: Array[float] = [0.0, 0.0, 0.0, 0.0]
	var before: Array[Vector3] = [Vector3.INF]
	var step: Callable = func(at: float) -> void:
		_move_kira(player, bike, animator, motion, at)
		var now: Vector3 = hair.direction(0)
		if at > 1.0:
			seen[0] = maxf(seen[0], rad_to_deg(now.angle_to(Vector3.DOWN)))
			seen[1] = maxf(seen[1], rad_to_deg(hair.direction(4).angle_to(Vector3.DOWN)))
			seen[2] = maxf(seen[2], rad_to_deg(now.angle_to(before[0])))
			seen[3] = maxf(seen[3], dog.global_position.distance_to(player.global_position) if dog != null else 0.0)
		before[0] = now
	await _run(title, player, animator.pose_modifier(), step)
	print("%-28s  hair rows at the end %s deg" % ["", range(5).map(func(line: int) -> int: return roundi(rad_to_deg(hair.direction(line).angle_to(Vector3.DOWN))))])
	print("%-28s  hair from the plumb %3.0f / %3.0f deg, most in a frame %4.1f deg, dog %.1f m" % ["", seen[0], seen[1], seen[2], seen[3]])
	_aim = Vector3.ZERO
	for one: Node in [dog, bike, player]:
		if one != null:
			one.free()


func _move_kira(player: Player, bike: Vehicle, animator: CharacterAnimator, motion: String, at: float) -> void:
	var speed: float = {"walk": 3.0, "run": 5.2, "ride_slow": 2.5, "ride_fast": 6.5, "ride_turn": 5.0}.get(motion, 0.0)
	if motion == "ride_brake":
		speed = 6.5 if fmod(at, 2.6) < 1.5 else 0.0
		speed = move_toward(player.velocity.length(), speed, 7.0 * DT)
	if motion == "ride_turn":
		player.rotation.y = sin(at * 1.6) * 1.2
	if motion == "spin":
		player.rotation.y = sin(at * 2.5) * 1.8
	player.velocity = -player.basis.z * speed
	player.global_position += player.velocity * DT
	if bike != null:
		bike.global_transform = player.global_transform
		bike.speed = speed
	animator.update(player.velocity, false, player.rotation.y, 0.0, DT)


## Runs one case for a while, measures it, and with a window takes a row of pictures from each side.
func _run(title: String, body: Node3D, pose: InteractionPose, step: Callable) -> void:
	var watch: RefCounted = PoseWatch.new(pose, WARM_UP)
	var total: int = int(SECONDS / DT) + WARM_UP
	var row: int = 0
	if _out.is_empty():
		_time = 0.0
		for frame: int in total:
			await _tick(step)
	else:
		_sheet = Image.create_empty(CELL.x * COLUMNS, CELL.y * VIEWS.size(), false, Image.FORMAT_RGB8)
		for view: String in VIEWS:
			_time = 0.0
			for frame: int in total:
				await _tick(step)
				_look(body, VIEWS[view])
				var every: int = (total - WARM_UP) / COLUMNS
				if frame >= WARM_UP and (frame - WARM_UP) % every == every - 1:
					await _shoot((frame - WARM_UP) / every, row)
			row += 1
			_row = row % OWN_PITCHES.size()
		_sheet.save_png("%s/%s.png" % [_out, title])
	watch.call(&"stop")
	print("%-28s%s" % [title, watch.call(&"line")])


func _tick(step: Callable) -> void:
	await get_tree().physics_frame
	step.call(_time)
	_time += DT


func _look(body: Node3D, from: Vector3) -> void:
	if _own:
		return
	var middle: Vector3 = body.global_position + Vector3.UP * (1.05 + 0.2 * (_zoom - 1.0)) + body.global_basis * _aim
	from *= 1.0 + _aim.length()
	_camera.global_position = middle + body.global_basis * from
	_camera.look_at(middle)
	_camera.reset_physics_interpolation()


func _shoot(column: int, row: int) -> void:
	if column >= COLUMNS:
		return
	await RenderingServer.frame_post_draw
	var shot: Image = get_viewport().get_texture().get_image()
	shot.convert(Image.FORMAT_RGB8)
	var wide: int = shot.get_height() * CELL.x / CELL.y
	shot = shot.get_region(Rect2i((shot.get_width() - wide) / 2, 0, wide, shot.get_height()))
	shot.resize(CELL.x, CELL.y, Image.INTERPOLATE_BILINEAR)
	_sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, CELL), Vector2i(column, row) * CELL)


func _build_stage() -> void:
	var sky: WorldEnvironment = WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color(0.5, 0.56, 0.64)
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.75, 0.75, 0.78)
	add_child(sky)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 35.0, 0.0)
	add_child(sun)
	var floor_body: StaticBody3D = StaticBody3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(400.0, 1.0, 400.0)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	floor_body.add_child(shape)
	var ground: MeshInstance3D = MeshInstance3D.new()
	ground.mesh = BoxMesh.new()
	(ground.mesh as BoxMesh).size = box.size
	floor_body.add_child(ground)
	floor_body.position.y = -0.5
	add_child(floor_body)
	_camera = Camera3D.new()
	_camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(22.5)) / _zoom))
	add_child(_camera)
	_camera.make_current()
