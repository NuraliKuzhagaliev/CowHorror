class_name RoomLight
extends Node3D
## Walls stop light. Without it the light of the night sky lies as bright on a cellar's floor as on the yard. A level tells
## where its rooms are: boxes in the world, each with its own share of the light of the open air. The shaders of the world
## read them (assets/shaders/room_light.gdshaderinc), so a room is dark whatever stands in it, and a lamp that hangs in a
## room lights nothing outside its walls (`adopt_lamps`).
##
## The eyes get used to the dark: with no light near them for some seconds one begins to see the edges of things (`eyes`),
## and the first light takes that away again. So there are two ways to be in somebody's house: seen and seeing, or blind and
## nearly unseen. Everything here is local: each peer has its own eyes.

## Most rooms of one map, and columns of the table.
const MOST: int = 24
## The number of the open air, for a light that must not come into any room.
const OPEN_AIR: int = 24
const COLUMNS: int = 3
## What a face is moved by along its normal before its room is asked (metres), as in the shader.
const BEFORE_A_FACE: float = 0.25
const EDGE: float = 0.22
const EYES_GAIN: float = 2.6
## So long nothing is seen, then by this second the eyes see what they can (seconds in the dark).
const EYES_FROM: float = 2.5
const EYES_BY: float = 9.0
## A light takes it all back in so many seconds.
const EYES_LOST: float = 0.35
## A lamp nearer than this keeps the eyes from it, a torch of a friend too.
const LAMP_NEAR: float = 6.0
const TORCH_NEAR: float = 9.0
## In the open the eyes see so much more of the night, at the most.
const EYES_OUTDOORS: float = 0.3
const LOOK_EVERY: float = 0.15
## The number of a lamp's room is told to the shader by its highlight, which nothing of the PS1 look uses.
const LAMP_MARK: float = 0.01
const TABLE: StringName = &"room_table"
const NUMBERS: Array[StringName] = [&"room_count", &"room_eyes", &"room_off"]
## Every light somebody carries is in it: torches, the lamps in the pockets, the farmer's lantern.
const CARRIED: StringName = &"carried_lights"

static var current: RoomLight


## A room of a map: `box` is its place (turned by `yaw` about the world's up), `share` how much of the light of the open
## air comes in, `dust` how much of it hangs there, `cold` whether the breath is seen.
class Room:
	extends RefCounted
	var called: String
	var box: AABB
	var yaw: float
	var share: float
	var full_share: float
	var dust: float
	var cold: bool

	func _init(name_of: String, box_of: AABB, share_of: float, dust_of: float, is_cold: bool = false, yaw_of: float = 0.0) -> void:
		called = name_of
		box = box_of
		share = share_of
		full_share = share_of
		dust = dust_of
		cold = is_cold
		yaw = yaw_of

	## How deep inside the room a point is, sideways (metres; below 0 outside).
	func depth(at: Vector3) -> float:
		var middle: Vector3 = box.get_center()
		var away: Vector2 = Vector2(at.x - middle.x, at.z - middle.z)
		var turned: Vector2 = Vector2(cos(yaw) * away.x + sin(yaw) * away.y, cos(yaw) * away.y - sin(yaw) * away.x).abs()
		if at.y <= box.position.y or at.y >= box.end.y:
			return -1.0
		return minf(box.size.x * 0.5 - turned.x, box.size.z * 0.5 - turned.y)


var rooms: Array[Room] = []
## 0..1: how far this player's eyes have got used to the dark.
var eyes: float = 0.0
## Seconds without a light.
var in_the_dark: float = 0.0

var _lamps: Array[Light3D] = []
var _look_clock: float = 0.0
var _is_lit: bool = true


## `holder` is the map whose lamps belong to these rooms.
static func create(level: Node3D, holder: Node3D, of_rooms: Array[Room]) -> RoomLight:
	var made: RoomLight = RoomLight.new()
	made.name = "RoomLight"
	made.rooms = of_rooms.slice(0, MOST - 1)
	level.add_child(made)
	made.adopt_lamps(holder)
	return made


func _enter_tree() -> void:
	current = self
	eyes = 0.0
	_push()


func _exit_tree() -> void:
	if current == self:
		current = null
		_clear()


## Nothing is a room (no level, or one that has none).
static func _clear() -> void:
	for parameter: StringName in NUMBERS:
		Settings.set_shader(parameter, 0.0)


static func empty_table() -> ImageTexture:
	return ImageTexture.create_from_image(Image.create_empty(COLUMNS, MOST, false, Image.FORMAT_RGBAF))


func _push() -> void:
	Settings.set_shader(TABLE, ImageTexture.create_from_image(table(rooms)))
	Settings.set_shader(&"room_count", float(rooms.size()))
	Settings.set_shader(&"room_eyes", eyes)


## The rooms as the shader reads them, a row for each.
static func table(of_rooms: Array[Room]) -> Image:
	var image: Image = Image.create_empty(COLUMNS, MOST, false, Image.FORMAT_RGBAF)
	for index: int in mini(of_rooms.size(), MOST):
		var room: Room = of_rooms[index]
		var middle: Vector3 = room.box.get_center()
		image.set_pixel(0, index, Color(middle.x, middle.z, room.box.size.x * 0.5, room.box.size.z * 0.5))
		image.set_pixel(1, index, Color(cos(room.yaw), sin(room.yaw), room.box.position.y, room.box.end.y))
		image.set_pixel(2, index, Color(room.share, float(_number(of_rooms, index)), 0.0, 0.0))
	return image


## The number of a room is the place of the first box of its name, and one more.
static func _number(of_rooms: Array[Room], index: int) -> int:
	for first: int in index:
		if of_rooms[first].called == of_rooms[index].called:
			return first + 1
	return index + 1


## The number of the room a point is in, 0 in the open.
func number_at(point: Vector3) -> int:
	for index: int in rooms.size():
		if rooms[index].depth(point) > 0.0:
			return _number(rooms, index)
	return 0


func room_at(point: Vector3) -> Room:
	for room: Room in rooms:
		if room.depth(point) > 0.0:
			return room
	return null


## A scene makes a room darker than the night leaves it: only this part of its share comes in (1: all of it again).
func darken(point: Vector3, part: float) -> void:
	var room: Room = room_at(point)
	if room == null:
		return
	for one: Room in rooms:
		if one.called == room.called:
			one.share = one.full_share * part
	Settings.set_shader(TABLE, ImageTexture.create_from_image(table(rooms)))


## The share of the light of the open air on a face here, as the shader reckons it.
func share_at(point: Vector3, normal: Vector3 = Vector3.ZERO) -> float:
	var before: Vector3 = point + normal * BEFORE_A_FACE
	var room: Room = room_at(before)
	if room == null:
		return 1.0
	var share: float = minf(lerpf(room.share, room.share * EYES_GAIN, eyes), maxf(room.share, 1.0))
	return lerpf(1.0, share, clampf(room.depth(before) / EDGE, 0.0, 1.0))


## How dusty the air is there, below 0 in the open (AirDust.dust_at).
func dust_at(point: Vector3) -> float:
	var room: Room = room_at(point)
	return room.dust if room != null else -1.0


func is_cold_at(point: Vector3) -> bool:
	var room: Room = room_at(point)
	return room != null and room.cold


## Every lamp of the map that hangs in a room lights that room alone.
func adopt_lamps(holder: Node3D) -> void:
	_lamps.clear()
	for node: Node in holder.find_children("Light", "Light3D", true, false):
		var lamp: Light3D = node as Light3D
		_lamps.append(lamp)
		mark(lamp, number_at(lamp.global_position))


static func mark(light: Light3D, number: int) -> void:
	light.light_specular = LAMP_MARK * number if number > 0 else 0.0


static func number_of(light: Light3D) -> int:
	return roundi(light.light_specular / LAMP_MARK) if light.light_specular < LAMP_MARK * (MOST + 0.5) else 0


func _process(delta: float) -> void:
	_look_clock -= delta
	if _look_clock <= 0.0:
		_look_clock = LOOK_EVERY
		_is_lit = _sees_a_light()
	_get_used(delta)


func _get_used(delta: float) -> void:
	var before: float = eyes
	in_the_dark = 0.0 if _is_lit else in_the_dark + delta
	if _is_lit:
		eyes = move_toward(eyes, 0.0, delta / EYES_LOST)
	else:
		eyes = maxf(eyes, smoothstep(EYES_FROM, EYES_BY, in_the_dark))
	if not is_equal_approx(before, eyes):
		Settings.set_shader(&"room_eyes", eyes)
		var sky: SkyRig = SkyRig.of(self)
		if sky != null:
			sky.eyes = 1.0 + EYES_OUTDOORS * eyes


## The light this player holds or stands in.
func _sees_a_light() -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return true
	return is_lit_at(camera.global_position)


func is_lit_at(eye: Vector3) -> bool:
	var here: int = number_at(eye)
	for node: Node in get_tree().get_nodes_in_group(CARRIED):
		var light: Light3D = node as Light3D
		if light != null and light.is_visible_in_tree() and light.light_energy > 0.05 and light.global_position.distance_to(eye) <= TORCH_NEAR:
			return true
	for lamp: Light3D in _lamps:
		if is_instance_valid(lamp) and lamp.is_visible_in_tree() and lamp.light_energy > 0.05 and lamp.global_position.distance_to(eye) <= LAMP_NEAR \
				and number_at(lamp.global_position) == here and _shines_on(lamp.global_position, eye):
			return true
	return false


## No wall between the lamp and the eyes.
func _shines_on(lamp: Vector3, eye: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, lamp.move_toward(eye, 0.4), 1)).is_empty()
