extends GutTest
## The torches, food and drink about the farm (FarmSupplies): how many of each, that each lies on something, that a walker
## gets to it and the ray of the use button hits it, that those lying open are seen from across the room, and the checkpoint.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const EYE: float = 1.62
## The ray of the use button (Interactor).
const REACH: float = 2.2
const RAY_MASK: int = 5

var _level: Node3D
var _supplies: FarmSupplies
var _reached: PackedVector3Array = []


func before_all() -> void:
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	_supplies = _level.get_node(FarmSupplies.NODE_NAME) as FarmSupplies
	# They fall onto what they lie on; then the doors are opened for the walker.
	await wait_seconds(2.0)
	var farm: Node3D = _level.get(&"farm") as Node3D
	for entry: Array in FarmsteadKit.DOORS.values():
		if not String(entry[0]) in FarmsteadKit.LOCKED:
			farm.get_node(NodePath(String(entry[0]))).free()
	for part: Openables.Part in _level.furniture.parts:
		_level.furniture.set_open(part, true)
	await wait_seconds(1.0)
	var bounds: MapBounds = _level.get_node(MapBounds.NODE_NAME) as MapBounds
	WalkFlood.leaks(bounds, [FarmFence.inside_spot() + Vector3.UP * 0.4], -4.4, _reached)


func after_all() -> void:
	_level.free()


func _count(table: Dictionary[String, Array]) -> Dictionary:
	var counts: Dictionary = {}
	for place: String in table:
		var id: StringName = ItemCatalog.id_of(_supplies.items[place].data)
		# Three makes of flashlight since the items of 2026-12-25: any of them is a flashlight.
		id = ItemCatalog.FLASHLIGHT if ItemCatalog.FLASHLIGHTS.has(id) else id
		counts[id] = int(counts.get(id, 0)) + 1
	return counts


func test_there_are_as_many_as_the_owner_asked_for() -> void:
	var twelve: Dictionary[String, Array] = FarmSupplies.IN_SIGHT.duplicate()
	twelve.merge(FarmSupplies.IN_FURNITURE)
	assert_eq(_count(twelve), {&"flashlight": 2, &"chocolate": 3, &"soda": 3, &"energy_drink": 4})
	assert_eq(FarmSupplies.IN_FURNITURE.size(), 6)
	assert_eq(_count(FarmSupplies.HARD_TO_GET), {&"flashlight": 1, &"chocolate": 1, &"soda": 1, &"energy_drink": 1})


func test_each_lies_where_it_was_put() -> void:
	for place: String in _supplies.items:
		if FarmSupplies.IN_FURNITURE.has(place):
			continue
		var item: WorldItem = _supplies.items[place]
		var put: Vector3 = item.home - Vector3.UP * FarmSupplies.LIFT
		assert_lt(Vector2(item.global_position.x - put.x, item.global_position.z - put.z).length(), 0.3, "%s has not rolled away" % place)
		assert_between(item.global_position.y - put.y, -0.05, 0.3, "%s lies on its place" % place)


## What a player standing there sees along a line to the item; null: the item itself.
func _in_the_way(eyes: Vector3, item: WorldItem) -> Object:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eyes, item.global_position, RAY_MASK)
	ray.collide_with_areas = true
	var hit: Dictionary = item.get_world_3d().direct_space_state.intersect_ray(ray)
	return null if hit.is_empty() or hit["collider"] == item else hit["collider"] as Object


func test_a_walker_gets_to_each_and_can_take_it() -> void:
	assert_gt(_reached.size(), 1000)
	for place: String in _supplies.items:
		var item: WorldItem = _supplies.items[place]
		var good: int = 0
		var blockers: Dictionary = {}
		for feet: Vector3 in _reached:
			var eyes: Vector3 = feet + Vector3.UP * EYE
			if eyes.distance_to(item.global_position) > REACH - 0.1:
				continue
			var other: Object = _in_the_way(eyes, item)
			if other == null:
				good += 1
			else:
				blockers[str(other)] = true
		assert_gt(good, 0, "%s from where one can stand (in the way: %s)" % [place, blockers.keys()])
		gut.p("%s: taken from %d cells" % [place, good])


## The chests and cupboards (that a hand then gets at it: test_farm_finds).
func test_a_walker_stands_before_everything_of_the_larder_and_every_find() -> void:
	var places: Dictionary[String, Vector3] = {}
	for called: String in (_level.get_node(FarmLarder.NODE_NAME) as FarmLarder).items:
		places[called] = (_level.get_node(FarmLarder.NODE_NAME) as FarmLarder).items[called].global_position
	for find: Node3D in (_level.get_node(FarmFinds.NODE_NAME) as FarmFinds).finds:
		places[String(find.name)] = (find as MeshInstance3D).global_transform * (find as MeshInstance3D).get_aabb().get_center()
	for called: String in places:
		var near: Array = Array(_reached).filter(func(feet: Vector3) -> bool:
			var eyes: Vector3 = feet + Vector3.UP * EYE
			return eyes.y > places[called].y and eyes.distance_to(places[called]) < REACH)
		assert_gt(near.size(), 0, called)


func test_what_lies_open_is_seen_from_across_the_room() -> void:
	for place: String in FarmSupplies.IN_SIGHT:
		var item: WorldItem = _supplies.items[place]
		var seen: int = 0
		for feet: Vector3 in _reached:
			var eyes: Vector3 = feet + Vector3.UP * EYE
			var gap: float = eyes.distance_to(item.global_position)
			if gap > 2.5 and gap < 8.0 and _in_the_way(eyes, item) == null:
				seen += 1
		assert_gt(seen, 8, place)


func test_a_checkpoint_brings_a_taken_one_back() -> void:
	var item: WorldItem = _supplies.items["BarKitchenTable"]
	assert_true(item.is_in_group(&"stateful"))
	var before: Dictionary = item.call(&"get_state")
	item.state = WorldItem.State.CONSUMED
	item.call(&"set_state", before)
	assert_eq(item.state, WorldItem.State.IN_WORLD)



## Those of the diary's second part lie under the ground (test_farm_under).
func test_every_paper_about_the_yard_can_be_taken() -> void:
	var papers: Papers = _level.get(&"papers") as Papers
	for id: String in papers.sheets:
		if Papers.sheet_number(id) >= Diary.FIRST_BELOW:
			assert_false(papers.sheets[id].visible, "%s is not there yet" % id)
			continue
		var body: StaticBody3D = papers.sheets[id]
		var good: int = 0
		for feet: Vector3 in _reached:
			if PaperSight.sees(body, feet + Vector3.UP * EYE, REACH - 0.1):
				good += 1
		assert_gt(good, 0, "%s from where one can stand" % id)
