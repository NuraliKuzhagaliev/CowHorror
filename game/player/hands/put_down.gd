class_name PutDown
extends RefCounted
## Laying a thing down with care: where the eyes rest, if there is something to lay it on; else on the floor before the
## feet. Whoever stands still lays it down and nobody hears it; whoever walks lets it fall (Inventory).

const NOWHERE: Transform3D = Transform3D(Basis.IDENTITY, Vector3.INF)
## The arm gets this far from the eyes (metres); the host believes a little more.
const REACH: float = 1.9
const BELIEVED: float = 2.15
## The body leans no further ahead than this for it (metres, flat).
const AHEAD: float = 1.05
const AT_THE_FEET: float = 0.62
## Faster than this on foot it is no laying down (m/s).
const STILL: float = 1.0
## A surface may slope this much (the rise of its normal).
const LEVEL: float = 0.75
## A place near the edge is moved this much towards the player, so often (metres).
const INWARDS: float = 0.04
const TRIES: int = 7
## The box of the thing for the question whether there is room, a little smaller than itself, and how high over the surface.
const ROOM: float = 0.9
const OFF: float = 0.002
const CORNER_REACH: float = 0.06
const CORNERS_NEEDED: int = 3
## Lower than this under the eyes one goes down on a knee for it (metres), for so long (seconds).
const KNEEL_UNDER: float = 1.15
const KNEEL_SECONDS: float = 0.55
## The thing is there after this long, and a heavy one (seconds).
const SECONDS: float = 0.30
const HEAVY_SECONDS: float = 0.45
const WORLD_LAYER: int = 1

## What a surface sounds like by what the floor says of itself (`step` or `surface` metadata)...
const BY_MARK: Dictionary[StringName, String] = {
	&"concrete": "on_stone", &"gravel": "on_stone", &"road": "on_stone", &"metal": "on_metal", &"wood": "on_wood", &"grass": "on_ground",
	&"hay": "on_ground", &"earth": "on_ground", &"mud": "on_ground",
}
## ...or by the name of the piece of the map it belongs to: the first that fits.
const BY_NAME: Dictionary[String, String] = {
	"catwalk": "on_metal", "stairs_ramp": "on_metal", "veh_": "on_metal", "barrel": "on_metal", "machine": "on_metal", "fridge": "on_metal",
	"house": "on_wood", "shelter": "on_wood", "cover": "on_wood", "table": "on_wood", "bench": "on_wood",
	"ground": "on_ground", "grass": "on_ground", "field": "on_ground", "hay": "on_ground", "underground": "on_ground",
}
const FLOOR_NEAR: float = 0.25


static func seconds_for(item: WorldItem) -> float:
	return HEAVY_SECONDS if ItemMatter.is_a_lift(item.data) else SECONDS


## Owner: standing, hands free, not hidden: it can be laid down.
static func may_lay(player: Player) -> bool:
	return Vector2(player.velocity.x, player.velocity.z).length() <= STILL and player.is_on_floor() and player.has_free_hands() and player.vehicle == null


## Where this thing would lie: where the player looks, else before their feet. Its origin is not finite: nowhere.
static func find(player: Player, item: WorldItem) -> Transform3D:
	var looked: Transform3D = where_looked(player, item)
	return looked if looked.origin.is_finite() else at_the_feet(player, item)


static func where_looked(player: Player, item: WorldItem) -> Transform3D:
	var eyes: Transform3D = player.view_transform()
	return _on(player, item, eyes.origin, eyes.origin - eyes.basis.z.normalized() * REACH)


static func at_the_feet(player: Player, item: WorldItem) -> Transform3D:
	var eyes: Vector3 = player.view_transform().origin
	return _on(player, item, eyes, player.global_position - player.global_basis.z * AT_THE_FEET + Vector3.DOWN * 0.1)


static func _on(player: Player, item: WorldItem, from: Vector3, to: Vector3) -> Transform3D:
	var hit: Dictionary = _ray(player, from, to)
	if hit.is_empty():
		return NOWHERE
	var at: Vector3 = hit["position"] as Vector3
	var back: Vector3 = Vector3(player.global_position.x - at.x, 0.0, player.global_position.z - at.z)
	var far: float = back.length()
	back = back.normalized()
	if far > AHEAD:
		at += back * (far - AHEAD)
	for i: int in TRIES:
		var there: Vector3 = at + back * INWARDS * i
		var under: Dictionary = _ray(player, there + Vector3.UP * 0.12, there + Vector3.DOWN * 0.12)
		if under.is_empty() or (under["normal"] as Vector3).y < LEVEL or under["collider"] is Vehicle:
			continue
		var place: Transform3D = _place(player, item, under)
		if _has_room(player, item, place) and _is_borne(player, item, place):
			return place
	return NOWHERE


## Level with what it lies on, turned as its carrier stands with it.
static func _place(player: Player, item: WorldItem, under: Dictionary) -> Transform3D:
	var normal: Vector3 = under["normal"] as Vector3
	var turned: Basis = Basis(Vector3.UP, player.global_rotation.y)
	if item.hold_grip().style == ItemGrip.Style.HANG:
		# Straight down, as it hung.
		turned *= item.hold_grip().turn
	if normal.y < 0.9999:
		turned = Basis(Quaternion(Vector3.UP, normal)) * turned
	return Transform3D(turned, (under["position"] as Vector3) + normal * (item.data.size.y / 2.0 + OFF))


static func _ray(player: Player, from: Vector3, to: Vector3) -> Dictionary:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, WORLD_LAYER, [player.get_rid()])
	return player.get_world_3d().direct_space_state.intersect_ray(ray)


static func _has_room(player: Player, item: WorldItem, place: Transform3D) -> bool:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = item.data.size * ROOM
	var room: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	room.shape = box
	room.transform = place.translated_local(Vector3.UP * item.data.size.y * (1.0 - ROOM) * 0.5)
	room.collision_mask = WORLD_LAYER | WorldItem.LAYER
	room.exclude = [player.get_rid(), item.get_rid()]
	return player.get_world_3d().direct_space_state.intersect_shape(room, 1).is_empty()


## It does not hang over an edge.
static func _is_borne(player: Player, item: WorldItem, place: Transform3D) -> bool:
	var half: Vector3 = item.data.size * 0.5 * ROOM
	var borne: int = 0
	for corner: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)]:
		var foot: Vector3 = place * Vector3(corner.x * half.x, -half.y + 0.02, corner.y * half.z)
		if not _ray(player, foot, foot - place.basis.y * CORNER_REACH).is_empty():
			borne += 1
	return borne >= CORNERS_NEEDED


## Host: this player can really lay it there: near enough, and no wall between.
static func is_allowed(player: Player, item: WorldItem, place: Transform3D) -> bool:
	if item == null or not place.is_finite() or absf(place.basis.determinant() - 1.0) > 0.05 or place.basis.y.y < LEVEL - 0.05:
		return false
	var eyes: Vector3 = player.view_transform().origin
	if eyes.distance_to(place.origin) > BELIEVED:
		return false
	return _ray(player, eyes, place.origin + Vector3.UP * (item.data.size.y * 0.5 + 0.05)).is_empty()


## One goes down on a knee for it.
static func is_low(player: Player, place: Transform3D) -> bool:
	return player.view_transform().origin.y - place.origin.y > KNEEL_UNDER


## Every peer: the thing touches down. Two sounds in one: its own and that of what it is laid on.
static func hear(player: Player, item: WorldItem, place: Transform3D) -> void:
	var at: Vector3 = place.origin - place.basis.y * item.data.size.y * 0.5
	WorldSfx.play_at(item, "set_" + ItemSounds.touch_of(item.data), at, -11.0, 1.0, 9.0)
	WorldSfx.play_at(item, surface(player, at), at, -13.0 if not ItemMatter.is_a_lift(item.data) else -7.0, 1.0 if not ItemMatter.is_a_lift(item.data) else 0.8, 9.0)


## What this place sounds like when something is laid on it.
static func surface(player: Player, at: Vector3) -> String:
	var hit: Dictionary = _ray(player, at + Vector3.UP * 0.08, at + Vector3.DOWN * 0.15)
	var node: Node = hit.get("collider") as Node
	var is_floor: bool = absf(at.y - player.global_position.y) < FLOOR_NEAR
	for i: int in 3:
		if node == null:
			break
		for mark: StringName in [&"step", &"surface"]:
			if node.has_meta(mark) and BY_MARK.has(StringName(str(node.get_meta(mark)))):
				return BY_MARK[StringName(str(node.get_meta(mark)))]
		for piece: String in BY_NAME:
			if String(node.name).to_lower().contains(piece):
				return BY_NAME[piece]
		node = node.get_parent()
	return "on_stone" if is_floor else "on_wood"
