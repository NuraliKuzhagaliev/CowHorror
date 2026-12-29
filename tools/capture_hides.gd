extends Node3D
## Every hiding place of the farm: what whoever hides sees (before, inside: ahead, left, right) and what friends see of
## them (from the front, from both sides, from above), two rows a place, three places a sheet, at quality LOW. Not shipped.
## godot --path . --resolution 640x360 res://tools/capture_hides.tscn -- OUT_PREFIX hero=0..3 [from=N] [to=N] [Name ...]

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const CELL: Vector2i = Vector2i(400, 225)
const COLUMNS: int = 4
const PLACES: int = 3
const FRIEND: int = 2

var _level: Node3D
var _own: Player
var _friend: Player
var _camera: Camera3D
var _lamp: OmniLight3D


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var hero: int = 1
	var from: int = 0
	var to: int = 999
	var names: PackedStringArray = PackedStringArray()
	for word: String in args.slice(1):
		if word.begins_with("hero="):
			hero = int(word.get_slice("=", 1))
		elif word.begins_with("from="):
			from = int(word.get_slice("=", 1))
		elif word.begins_with("to="):
			to = int(word.get_slice("=", 1))
		else:
			names.append(word)
	Settings.quality = Settings.Quality.LOW
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	(_level.get(&"story") as Node).set_physics_process(false)
	(_level.get(&"cages") as Node).set_physics_process(false)
	await _wait(5)
	var under: FarmUnderground = FarmUnderground.current
	under.set_physics_process(false)
	under._apply_stage(UndergroundRules.Stage.OPEN, true)
	_camera = Camera3D.new()
	_camera.fov = 75.0
	_camera.near = 0.03
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_camera)
	_lamp = OmniLight3D.new()
	_lamp.omni_range = 6.0
	_lamp.light_energy = 1.3
	add_child(_lamp)
	var spots: Array[HideSpot] = []
	for node: Node in get_tree().get_nodes_in_group(&"hide_spots"):
		if names.is_empty() or names.has(String(node.name)):
			spots.append(node as HideSpot)
	spots = spots.slice(from, to)
	var sheet: Image
	for index: int in spots.size():
		var row: int = index % PLACES
		if row == 0:
			sheet = Image.create_empty(CELL.x * COLUMNS, CELL.y * 2 * mini(PLACES, spots.size() - index), false, Image.FORMAT_RGB8)
		var shots: Array[Image] = await _look(spots[index], hero)
		for column: int in shots.size():
			sheet.blit_rect(shots[column], Rect2i(Vector2i.ZERO, CELL), Vector2i(column % COLUMNS, row * 2 + column / COLUMNS) * CELL)
		print("ROW %d %s kind %s size %.2v eyes %.2f" % [row, spots[index].name, HideSpot.Kind.keys()[spots[index].kind], spots[index].size, spots[index].eye_height])
		if row == PLACES - 1 or index == spots.size() - 1:
			sheet.save_jpg("%s_%d.jpg" % [args[0], from + index / PLACES * PLACES], 0.86)
	get_tree().quit()


func _physics_process(delta: float) -> void:
	if is_instance_valid(_friend):
		_friend.animator.update(Vector3.ZERO, false, _friend.rotation.y, 0.0, delta)


func _look(spot: HideSpot, hero: int) -> Array[Image]:
	var out: Vector3 = -spot.global_basis.z
	var shots: Array[Image] = []
	_lamp.global_position = spot.exit_position() + Vector3.UP * minf(1.9, spot.size.y + 0.7) + out * 0.2
	_own = _person(1, hero, spot.exit_position())
	await _wait(8)
	_own.rotation.y = atan2(out.x, out.z)
	_own.set_pitch(-0.25)
	await _wait(6)
	shots.append(await _shot(_own.camera()))
	spot._apply_enter(1)
	await _wait(75)
	for turn: float in [0.0, 0.85, -0.85]:
		_own.rotation.y = spot.global_rotation.y + turn
		_own.set_pitch(-0.12)
		await _wait(5)
		shots.append(await _shot(_own.camera()))
	spot._apply_leave(1)
	_own.hiding.reset()
	_own.free()
	await _wait(2)
	_friend = _person(FRIEND, hero, spot.exit_position())
	await _wait(3)
	spot._apply_enter(FRIEND)
	_friend.global_position = spot.slot_position(0)
	_friend.rotation.y = spot.global_rotation.y
	await _wait(80)
	var middle: Vector3 = spot.global_position + Vector3.UP * minf(spot.size.y * 0.6, 1.1)
	for side: float in [0.0, 0.95, -0.95]:
		_camera.global_position = _clear(middle, spot.global_position + out.rotated(Vector3.UP, side) * 2.3 + Vector3.UP * minf(1.62, spot.size.y + 0.75))
		_camera.look_at(middle)
		shots.append(await _shot(_camera))
	_camera.global_position = spot.global_position + out * 1.4 + Vector3.UP * 3.0
	_camera.look_at(spot.global_position + Vector3.UP * 0.2)
	shots.append(await _shot(_camera))
	spot._apply_leave(FRIEND)
	_friend.hiding.reset()
	_friend.free()
	await _wait(2)
	return shots


## The camera on this side of any wall.
func _clear(middle: Vector3, wanted: Vector3) -> Vector3:
	var start: Vector3 = middle + (wanted - middle).normalized() * 0.75
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(start, wanted, 1)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	return wanted if hit.is_empty() else start.lerp(hit["position"] as Vector3, 0.92)


func _person(peer: int, hero: int, at: Vector3) -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = str(peer)
	player.character = hero
	player.position = at
	add_child(player)
	return player


func _shot(camera: Camera3D) -> Image:
	camera.make_current()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var shot: Image = get_viewport().get_texture().get_image()
	shot.convert(Image.FORMAT_RGB8)
	shot.resize(CELL.x, CELL.y, Image.INTERPOLATE_BILINEAR)
	return shot


func _wait(frames: int) -> void:
	for i: int in frames:
		await get_tree().physics_frame
