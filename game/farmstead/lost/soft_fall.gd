class_name SoftFall
extends RefCounted
## Where the things of somebody fall whom the farmer has got (`Inventory.drop_all`): on the nearest bare floor where a
## friend can walk up to them. Not into a wall, under a bed or the truck, into the hay of a hiding place, on top of the
## bales he was plucked from, nor into a hole one has to creep into, as long as there is anything better near. Host only.

## So far round the body a better place is looked for, in rings this far apart, in so many directions.
const REACH: float = 4.6
const RING: float = 0.4
const WAYS: int = 12
## A body that comes to fetch them, on its feet and bent down.
const WIDE: float = 0.3
const STANDS: float = 1.75
const CREEPS: float = 0.95
## Looked for from this high over the feet; the floor may lie so far under them (bales, a table, the hay loft).
const CHEST: float = 0.9
const FALLS: float = 3.4
const RISES: float = 0.35
## The floor is no steeper than this (the cosine).
const LEVEL: float = 0.8
## A walker's way (the farmer's mesh) ends this near to it.
const WAY_ENDS: float = 0.35
## No further off than this it is taken to the nearest of those ways.
const WAY_WITHIN: float = 7.0
## Round a hiding place.
const BESIDE_A_HIDE: float = 0.2
## Several things do not fall on one heap: the next ones lie this far from the first.
const APART: float = 0.36
const WORLD: int = 1

var _space: PhysicsDirectSpaceState3D
var _tree: SceneTree
var _map: RID


## `ways` is the mesh of the farmer's ways: whatever is on it and joined to the yard can be walked to.
func _init(world: World3D, tree: SceneTree, ways: RID) -> void:
	_space = world.direct_space_state
	_tree = tree
	_map = ways


## The floor for what this player carries.
func floor_for(player: Player) -> Vector3:
	var spot: HideSpot = player.hiding.spot if player.hiding != null and player.hiding.is_in_spot() else null
	return floor_near(spot.exit_position() if spot != null else player.global_position)


## The nearest good floor to these feet; the feet themselves where there is none.
func floor_near(feet: Vector3) -> Vector3:
	var from: Vector3 = feet
	if not FarmFence.is_inside(feet):
		if Vector2(feet.x, feet.z).distance_to(FarmFence.GAP_AT) > REACH:
			# Out in the corn nobody can fetch it anyway: KeyItemKeeper brings it home.
			return feet
		from = Vector3(FarmFence.inside_spot().x, feet.y, FarmFence.inside_spot().z)
	for from_the_yard: bool in [true, false]:
		for tall: float in [STANDS, CREEPS]:
			var found: Vector3 = _nearest(from, tall, from_the_yard)
			if found.is_finite():
				return found
		# Out of the silo, off a roof: where a walker's way passes. Never up through the ground into the yard: nobody would
		# look for it there. Under the ground, where his ways are not joined to those of the yard, any free floor will do.
		var on_the_way: Vector3 = _nearest_way(from) if from_the_yard else Vector3.INF
		if on_the_way.is_finite():
			return on_the_way
	return from


## Where the n-th of several things lies round the first (n from 0).
func beside(at: Vector3, index: int) -> Vector3:
	if index == 0:
		return at
	for turn: int in 6:
		var next: Vector3 = at + Vector3.RIGHT.rotated(Vector3.UP, (index * 2.4) + turn * TAU / 6.0) * APART
		if _is_clear(at + Vector3.UP * 0.4, next + Vector3.UP * 0.4) and absf(_floor_under(next + Vector3.UP * CHEST).y - at.y) < 0.12:
			return next
	return at


func _nearest_way(from: Vector3) -> Vector3:
	if not _has_ways():
		return Vector3.INF
	var at: Vector3 = NavigationServer3D.map_get_closest_point(_map, from)
	var is_there: bool = at.y < from.y + CHEST and at.y > from.y - FALLS and Vector2(at.x - from.x, at.z - from.z).length() < WAY_WITHIN
	return at if is_there and is_walked_to(at) else Vector3.INF


func _nearest(feet: Vector3, tall: float, from_the_yard: bool) -> Vector3:
	var chest: Vector3 = feet + Vector3.UP * CHEST
	for ring: int in ceili(REACH / RING):
		for way: int in (WAYS if ring > 0 else 1):
			var over: Vector3 = chest + Vector3.RIGHT.rotated(Vector3.UP, way * TAU / WAYS + ring * 0.26) * RING * ring
			# Never through a wall.
			if ring > 0 and not _is_clear(chest, over):
				continue
			var at: Vector3 = _floor_under(over)
			if at.is_finite() and is_good(at, tall, from_the_yard):
				return at
	return Vector3.INF


func _floor_under(over: Vector3) -> Vector3:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(over, over + Vector3.DOWN * (CHEST + FALLS), WORLD)
	var hit: Dictionary = _space.intersect_ray(ray)
	if hit.is_empty() or (hit["normal"] as Vector3).y < LEVEL or (hit["position"] as Vector3).y > over.y - CHEST + RISES:
		return Vector3.INF
	return hit["position"]


func _is_clear(from: Vector3, to: Vector3) -> bool:
	return _space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, WORLD)).is_empty()


## Somebody `tall` can stand on it, it is no part of a hiding place, and one gets there from the yard.
func is_good(at: Vector3, tall: float = STANDS, from_the_yard: bool = true) -> bool:
	return FarmFence.is_inside(at) and _fits(at, tall) and not is_in_a_hide(at) and (not from_the_yard or is_walked_to(at))


func _fits(at: Vector3, tall: float) -> bool:
	var body: CapsuleShape3D = CapsuleShape3D.new()
	body.radius = WIDE
	body.height = tall
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = WORLD
	query.transform = Transform3D(Basis(), at + Vector3.UP * (tall / 2.0 + 0.06))
	return _space.intersect_shape(query, 1).is_empty()


func is_in_a_hide(at: Vector3) -> bool:
	for node: Node in _tree.get_nodes_in_group(&"hide_spots"):
		var spot: HideSpot = node as HideSpot
		if spot == null:
			continue
		var off: Vector3 = (spot.global_transform.affine_inverse() * at).abs()
		if off.x < spot.size.x / 2.0 + BESIDE_A_HIDE and off.z < spot.size.z / 2.0 + BESIDE_A_HIDE and off.y < spot.size.y:
			return true
	return false


## Whether a walker gets there from the yard. While the ways are not known yet: yes.
func is_walked_to(at: Vector3) -> bool:
	if not _has_ways():
		return true
	var way: PackedVector3Array = NavigationServer3D.map_get_path(_map, FarmHunters.REST_AT, at, false)
	if way.is_empty():
		return false
	var off: Vector3 = way[way.size() - 1] - at
	return Vector2(off.x, off.z).length() < WAY_ENDS and absf(off.y) < WAY_ENDS * 1.5


func _has_ways() -> bool:
	return _map.is_valid() and NavigationServer3D.map_get_iteration_id(_map) > 0 and not NavigationServer3D.map_get_regions(_map).is_empty()
