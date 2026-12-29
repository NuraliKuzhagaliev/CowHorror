extends GutTest
## The farmer's ways on the artist's map: every point of his rounds, the garage by its back door, the passage from the
## house to the cowshed and the places of the parts lie on one navigation mesh.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const FROM: String = "marker_farmer_spawn"
## Where he has to get to besides his rounds, and how near the mesh must come (a bench or a shelf holds some parts).
const PLACES: Dictionary[String, float] = {
	"marker_garage_back_door": 0.8, "marker_passage_house_cowshed": 0.8, "marker_friend_sacking": 1.2, "marker_gate_lock": 1.0,
	"marker_house_north_door": 0.8, "marker_house_west_door": 0.8, "marker_farmer_first_seen": 0.8,
	"part_spawn_battery_01": 1.8, "part_spawn_wheel_01": 1.6, "part_spawn_jack_01": 1.8, "part_spawn_fanbelt_01": 1.8,
	"part_spawn_key_01": 2.0, "part_spawn_fuel_can_01": 1.6,
}
## In front of the truck and behind it, inside the garage.
const IN_THE_GARAGE: Array[Vector3] = [Vector3(90.2, 0.1, -69.4), Vector3(94.0, 0.1, -72.4)]

var _level: Node3D


func before_all() -> void:
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	# The mesh is on the map only after the server has taken it in.
	await wait_until(func() -> bool: return _gap_to(SteppeKit.marker(_level.farm, "farmer_patrol_01")) < 1.0, 5.0)


func after_all() -> void:
	_level.free()


func _gap_to(to: Vector3) -> float:
	var map: RID = _level.hunters.farmer_map
	var way: PackedVector3Array = NavigationServer3D.map_get_path(map, SteppeKit.marker(_level.farm, FROM), to, true)
	return INF if way.is_empty() else way[way.size() - 1].distance_to(to)


func test_he_gets_to_every_point_of_his_rounds() -> void:
	var points: int = 0
	for row: String in FarmHunters.ROUNDS:
		if FarmHunters.ROUNDS[row] == &"under":
			# Shut for now: test_farm_under looks at them.
			continue
		for node: Node in _level.farm.find_children(row + "*", "Node3D", true, false):
			points += 1
			assert_lt(_gap_to((node as Node3D).global_position), 0.8, String(node.name))
	assert_gt(points, 35)


func test_he_gets_to_the_places_of_the_story() -> void:
	for place: String in PLACES:
		assert_lt(_gap_to(SteppeKit.marker(_level.farm, place)), PLACES[place], place)
	for at: Vector3 in IN_THE_GARAGE:
		assert_lt(_gap_to(at), 0.8, "in the garage %s" % at)


func test_he_does_not_get_out_through_the_gap() -> void:
	assert_gt(_gap_to(SteppeKit.marker(_level.farm, "marker_fence_crawl_out")), 0.9)


## Shut, the big gate of the garage is a wall for him: he goes round to the back door. Broken, he goes straight in.
func test_he_goes_through_the_garage_gate_only_when_it_is_broken() -> void:
	var gate: Vector3 = _level.garage_gate.global_position
	var out: Vector3 = gate + Vector3(4.0, 0.1, 0.0)
	assert_gt(_way_length(out, IN_THE_GARAGE[1]), 20.0, "round the garage")
	_level.hunters.open_garage_way(true)
	await wait_until(func() -> bool: return _way_length(out, IN_THE_GARAGE[1]) < 14.0, 3.0)
	assert_lt(_way_length(out, IN_THE_GARAGE[1]), 14.0, "through the gate")
	_level.hunters.open_garage_way(false)
	await wait_until(func() -> bool: return _way_length(out, IN_THE_GARAGE[1]) > 20.0, 3.0)
	assert_gt(_way_length(out, IN_THE_GARAGE[1]), 20.0, "a checkpoint shuts it again")


func _way_length(from: Vector3, to: Vector3) -> float:
	var way: PackedVector3Array = NavigationServer3D.map_get_path(_level.hunters.farmer_map, from, to, true)
	var length: float = 0.0
	for index: int in range(1, way.size()):
		length += way[index].distance_to(way[index - 1])
	return length if not way.is_empty() and way[way.size() - 1].distance_to(to) < 1.0 else INF


## The ways underground open while they play: the new map is made in the background (the picture stood still for a third of
## a second), he goes by the old one until then, and of two orders the later one counts.
func test_a_new_map_comes_without_a_freeze_and_the_last_order_counts() -> void:
	var hunters: FarmHunters = _level.hunters
	var old: NavigationMesh = hunters.region.navigation_mesh
	hunters.rebake(true, [])
	assert_eq(hunters.region.navigation_mesh, old, "nobody waits for it")
	assert_lt(_gap_to(SteppeKit.marker(_level.farm, "farmer_patrol_01")), 0.8, "he has his ways meanwhile")
	await wait_until(func() -> bool: return hunters.region.navigation_mesh != old, 5.0)
	assert_almost_eq(hunters.region.navigation_mesh.agent_height, FarmHunters.NAV_HEIGHT_CRAWLING, 0.01)
	hunters.rebake(true, [])
	hunters.rebake(false, [])
	await wait_until(func() -> bool: return hunters.region.navigation_mesh.agent_height > 1.0, 5.0)
	await wait_seconds(0.8)
	assert_almost_eq(hunters.region.navigation_mesh.agent_height, FarmHunters.NAV_HEIGHT, 0.01, "shut again, though both were asked for")
	assert_gt(hunters.region.navigation_mesh.get_polygon_count(), 100)
