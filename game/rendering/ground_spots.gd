class_name GroundSpots
extends Node3D
## Everything stands on the ground: a soft dark spot under whoever stands, walks or lies there, and suddenly they weigh
## something. A thing that falls sees its spot come to meet it. One in each level, local to every peer; it finds the bodies
## by itself, so nobody has to ask for a spot.

## Spots are seen this near (metres), and those of small things only so near.
const NEAR: float = 26.0
const ITEMS_NEAR: float = 12.0
const LOOK_EVERY: float = 0.4
const MOST: int = 40
const DEEP: float = 0.9
const STRENGTH: float = 0.72
## The middle of a spot is all dark, this share of the way out; from there it fades.
const CORE: float = 0.3
## A thing in the air has its spot under it from this height on (metres).
const FALLS_FROM: float = 2.2
const FALL_EVERY: float = 0.1
const PICTURE: int = 32
## Across and along, in metres.
const BODY: Vector2 = Vector2(0.9, 0.9)
const GIANT: Vector2 = Vector2(1.4, 1.5)
const COW: Vector2 = Vector2(1.3, 2.7)
const HERD: Vector2 = Vector2(1.1, 2.2)
const DOG: Vector2 = Vector2(0.5, 1.0)
const BENCH: Vector2 = Vector2(2.3, 1.7)
const BIKE: Vector2 = Vector2(0.7, 2.1)
const CAR: Vector2 = Vector2(2.2, 4.8)
const HEAVY: Vector2 = Vector2(0.6, 0.6)
const SMALL: Vector2 = Vector2(0.24, 0.24)

static var _picture: ImageTexture

## Instance number of a body -> its spot. Numbers and not the bodies: one that is freed between two looks is still found.
var _spots: Dictionary[int, Decal] = {}

var _clock: float = 0.0
var _fall_clock: float = 0.0
## Those that are in no group: people and the dog of the story.
var _people: Array[Node3D] = []


static func create(level: Node3D) -> GroundSpots:
	var made: GroundSpots = GroundSpots.new()
	made.name = "GroundSpots"
	level.add_child(made)
	return made


func _ready() -> void:
	_find_people.call_deferred()
	get_tree().node_added.connect(_on_added)


func _exit_tree() -> void:
	get_tree().node_added.disconnect(_on_added)


func _find_people() -> void:
	if is_inside_tree():
		for kind: String in ["ArmanNpc", "StrayDog", "BenchCouple"]:
			for node: Node in get_parent().find_children("*", kind, true, false):
				_on_added(node)


func _on_added(node: Node) -> void:
	if (node is ArmanNpc or node is StrayDog or node is BenchCouple) and not _people.has(node as Node3D):
		_people.append(node as Node3D)


## The spot under this body, or null.
func spot_of(body: Node3D) -> Decal:
	return _spots.get(body.get_instance_id())


func count() -> int:
	return _spots.size()


## How large the spot of this body is, or nothing when it has none now: it rides, hides, or stands on her claws.
static func size_of(body: Node3D) -> Vector2:
	if not body.is_inside_tree() or not body.is_visible_in_tree():
		return Vector2.ZERO
	if body is Player:
		var player: Player = body as Player
		return BODY if player.vehicle == null and not player.hiding.is_in_spot() and player.carrier == null else Vector2.ZERO
	if body is FarmsteadFarmer:
		return GIANT
	if body is Zorka:
		var cow: Zorka = body as Zorka
		return COW if cow.leg_length <= 0.05 and cow.state != Zorka.State.BACKSTAGE else Vector2.ZERO
	if body is HerdCow:
		return HERD
	if body is StrayDog:
		return DOG
	if body is BenchCouple:
		return BENCH
	if body is Vehicle:
		return BIKE if (body as Vehicle).kind == Vehicle.Kind.BIKE else CAR
	if body is WorldItem:
		var item: WorldItem = body as WorldItem
		if item.state != WorldItem.State.IN_WORLD or item.holder_id != 0:
			return Vector2.ZERO
		return HEAVY if item.data.is_heavy else SMALL
	return BODY


func _process(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	_clock -= delta
	if _clock <= 0.0:
		_clock = LOOK_EVERY
		look_round(camera.global_position)
	_fall_clock -= delta
	var looks_down: bool = _fall_clock <= 0.0
	if looks_down:
		_fall_clock = FALL_EVERY
	for number: int in _spots:
		var body: Node3D = instance_from_id(number) as Node3D
		if body == null or not body.is_inside_tree():
			continue
		if body is WorldItem:
			if looks_down:
				_follow_item(body as WorldItem, _spots[number])
			continue
		var place: Transform3D = body.get_global_transform_interpolated()
		_spots[number].global_transform = Transform3D(Basis(Vector3.UP, place.basis.get_euler().y), place.origin + Vector3.UP * 0.1)


## Gives a spot to every body near and takes it from those that are gone, hidden or far.
func look_round(eye: Vector3) -> void:
	var near: Array[Node3D] = []
	for group: StringName in [&"players", &"monsters", &"herd_cows", &"vehicles"] as Array[StringName]:
		for node: Node in get_tree().get_nodes_in_group(group):
			_consider(node as Node3D, eye, NEAR, near)
	_people = _people.filter(func(one: Variant) -> bool: return is_instance_valid(one))
	for one: Node3D in _people:
		_consider(one, eye, NEAR, near)
	for node: Node in get_tree().get_nodes_in_group(WorldItem.GROUP):
		_consider(node as Node3D, eye, ITEMS_NEAR, near)
	for number: int in _spots.keys():
		var body: Node3D = instance_from_id(number) as Node3D
		if body == null or not near.has(body):
			_spots[number].queue_free()
			_spots.erase(number)
	for body: Node3D in near:
		if spot_of(body) == null and _spots.size() < MOST:
			_spots[body.get_instance_id()] = _spot(size_of(body))


func _consider(body: Node3D, eye: Vector3, reach: float, near: Array[Node3D]) -> void:
	if body != null and not near.has(body) and body.is_inside_tree() and body.global_position.distance_to(eye) <= reach and size_of(body) != Vector2.ZERO:
		near.append(body)


## A thing lies on the floor or falls towards it: the lower it is the smaller and darker its spot.
func _follow_item(item: WorldItem, spot: Decal) -> void:
	var from: Vector3 = item.global_position + Vector3.UP * 0.1
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * (FALLS_FROM + 0.1), 1)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	spot.visible = not hit.is_empty()
	if hit.is_empty():
		return
	var height: float = maxf(from.y - 0.1 - (hit["position"] as Vector3).y, 0.0)
	var up: float = clampf(height / FALLS_FROM, 0.0, 1.0)
	var size: Vector2 = size_of(item) * (1.25 + up)
	spot.size = Vector3(maxf(size.x, 0.05), 0.5, maxf(size.y, 0.05))
	spot.modulate.a = STRENGTH * (1.0 - up) * (1.0 - up)
	spot.global_transform = Transform3D(Basis.IDENTITY, hit["position"])


func _spot(size: Vector2) -> Decal:
	var spot: Decal = Decal.new()
	spot.name = "Spot"
	spot.texture_albedo = picture()
	spot.modulate = Color(0.0, 0.0, 0.0, STRENGTH)
	spot.size = Vector3(size.x, DEEP, size.y)
	spot.upper_fade = 0.4
	spot.lower_fade = 0.6
	spot.normal_fade = 0.6
	spot.cull_mask = 1
	spot.distance_fade_enabled = true
	spot.distance_fade_begin = NEAR - 9.0
	spot.distance_fade_length = 8.0
	spot.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(spot, true)
	return spot


## A soft round spot, made once.
static func picture() -> ImageTexture:
	if _picture == null:
		var image: Image = Image.create_empty(PICTURE, PICTURE, true, Image.FORMAT_RGBA8)
		for y: int in PICTURE:
			for x: int in PICTURE:
				var far: float = ((Vector2(x, y) + Vector2(0.5, 0.5)) / PICTURE * 2.0 - Vector2.ONE).length()
				image.set_pixel(x, y, Color(0.0, 0.0, 0.0, 1.0 - smoothstep(CORE, 1.0, far)))
		image.generate_mipmaps()
		_picture = ImageTexture.create_from_image(image)
	return _picture
