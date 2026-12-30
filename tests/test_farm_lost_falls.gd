extends GutTest
## Where the keys come to lie when the farmer gets somebody (`SoftFall`): from many places all over the farm, hiding places,
## bales, the truck and the catwalk among them, each time where a friend can walk up, see them and take them.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const EYE: float = 1.62
const REACH: float = 2.1
const RAY_MASK: int = 5
const IN_THE_YARD: int = 40
## Tight or high places where he gets people, besides the hiding places.
const HARD: Dictionary[String, Vector3] = {
	"on the bales of the hay barn": Vector3(12.0, 2.45, -32.5), "at the wheel's place": Vector3(12.6, 0.1, -30.4),
	"on the catwalk": Vector3(118.0, 4.05, -27.2), "in the bed of the truck": Vector3(92.9, 1.0, -70.0),
	"in the cab": Vector3(94.7, 0.7, -70.4), "under the truck": Vector3(94.4, 0.12, -70.0),
	"between truck and wall": Vector3(94.4, 0.1, -67.6), "at the belt": Vector3(41.9, 0.1, -5.9),
	"at the jack": Vector3(88.1, 0.1, -95.2), "in the cellar": Vector3(64.8, -2.0, -41.2),
	"at the bedroom door": Vector3(64.8, 3.65, -40.6), "in the hole of the fence": Vector3(76.0, 0.05, 0.1),
	"at the main gate": Vector3(138.6, 0.05, -70.0), "on the stairs": Vector3(103.8, 2.0, -21.8),
	"in the grain of the silo": Vector3(112.0, 0.3, -92.0), "between the cages": Vector3(13.5, 0.05, -68.9),
	"in the corner of the yard": Vector3(1.0, 0.05, -109.0), "behind the combine": Vector3(44.6, 0.05, -89.8),
}

var _level: Node3D
var _reached: PackedVector3Array = []
var _fall: SoftFall


func before_all() -> void:
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	await wait_until(func() -> bool: return NavigationServer3D.map_get_iteration_id(_level.hunters.farmer_map) > 1, 6.0)
	await wait_seconds(1.0)
	_fall = SoftFall.new(_level.get_world_3d(), get_tree(), _level.hunters.farmer_map)


func after_all() -> void:
	_level.free()


## Called -> [the feet of whoever he gets there, where one looks for a floor from].
func _places() -> Dictionary[String, Array]:
	var found: Dictionary[String, Array] = {}
	for node: Node in get_tree().get_nodes_in_group(&"hide_spots"):
		var spot: HideSpot = node as HideSpot
		# Those under the ground come later in the story (test_farm_lost.gd).
		if spot.global_position.y > -1.0:
			found[String(spot.name)] = [spot.slot_position(0), spot.exit_position()]
	for called: String in HARD:
		found[called] = [HARD[called], HARD[called]]
	var luck: RandomNumberGenerator = RandomNumberGenerator.new()
	luck.seed = 3107
	var inside: Array[Vector3] = []
	for cell: Vector3 in _reached:
		if FarmFence.is_inside(cell) and cell.y > -1.0:
			inside.append(cell)
	for index: int in IN_THE_YARD:
		var at: Vector3 = inside[luck.randi() % inside.size()]
		found["cell %d" % index] = [at, at]
	return found


func _drop(called: String, at: Vector3) -> WorldItem:
	var keys: WorldItem = StartKit.WORLD_ITEM.instantiate() as WorldItem
	keys.name = called.to_pascal_case()
	keys.data = N2Items.data("pickup_keys")
	# They do not knock each other about: only the world stops them.
	_level.add_child(keys)
	keys.collision_mask = 1
	keys.global_position = at + Vector3.UP * Inventory.DROP_ALL_HIGH
	return keys


## From how many places where one can stand they are seen and within the reach of the hand.
func _taken_from(keys: WorldItem) -> int:
	var good: int = 0
	for feet: Vector3 in _reached:
		var eyes: Vector3 = feet + Vector3.UP * EYE
		if eyes.distance_to(keys.global_position) > REACH:
			continue
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eyes, keys.global_position, RAY_MASK)
		var hit: Dictionary = keys.get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty() and hit["collider"] is WorldItem:
			good += 1
	return good


func test_the_keys_of_whoever_is_caught_can_be_fetched_from_everywhere() -> void:
	for entry: Array in FarmsteadKit.DOORS.values():
		if not String(entry[0]) in FarmsteadKit.LOCKED:
			_level.farm.get_node(NodePath(String(entry[0]))).free()
	await wait_physics_frames(2)
	WalkFlood.leaks(_level.get_node(MapBounds.NODE_NAME) as MapBounds, [FarmFence.inside_spot() + Vector3.UP * 0.4], -4.4, _reached)
	assert_gt(_reached.size(), 1000)
	var places: Dictionary[String, Array] = _places()
	assert_gt(places.size(), 60)
	var before: Dictionary[String, WorldItem] = {}
	var after: Dictionary[String, WorldItem] = {}
	var took: int = 0
	for called: String in places:
		before[called] = _drop("Old " + called, places[called][0])
		var began: int = Time.get_ticks_usec()
		var floor_at: Vector3 = _fall.floor_near(places[called][1])
		var spent: int = Time.get_ticks_usec() - began
		took = maxi(took, spent)
		if spent > 4000:
			gut.p("%s: %.1f ms" % [called, spent / 1000.0])
		after[called] = _drop("New " + called, floor_at)
	await wait_seconds(2.5)
	var lost_before: int = 0
	for called: String in places:
		var old: int = _taken_from(before[called])
		var now: int = _taken_from(after[called])
		var lies: Vector3 = after[called].global_position
		if old == 0 or _fall.is_in_a_hide(before[called].global_position):
			lost_before += 1
		gut.p("%-32s caught %s  before: %d %s  now: %d %s %.1f m off, %s (%.0f m)" % [called, (places[called][0] as Vector3).snappedf(0.1),
			old, before[called].global_position.snappedf(0.1), now, lies.snappedf(0.1), Vector2(lies.x - places[called][0].x, lies.z - places[called][0].z).length(),
			TranslationServer.translate(FarmPlaces.name_at(lies)), _gap(lies)])
		assert_gt(now, 0, "%s: nobody can take them at %s" % [called, lies])
		assert_true(FarmFence.is_inside(lies), called)
		assert_false(_fall.is_in_a_hide(lies), "%s: in a hiding place" % called)
		assert_lt(lies.distance_to(places[called][0]), 7.0, "%s: not far from where it happened" % called)
	gut.p("%d places; as it was: %d out of reach or in a hiding place; the longest search %.1f ms" % [places.size(), lost_before, took / 1000.0])


func _gap(at: Vector3) -> float:
	var nearest: float = INF
	for called: String in FarmPlaces.BESIDE:
		nearest = minf(nearest, FarmPlaces.gap_to(FarmPlaces.BESIDE[called], at))
	return nearest


func test_several_things_do_not_fall_on_one_heap() -> void:
	var first: Vector3 = _fall.floor_near(Vector3(60.0, 0.1, -20.0))
	var second: Vector3 = _fall.beside(first, 1)
	var third: Vector3 = _fall.beside(first, 2)
	assert_almost_eq(first.distance_to(second), SoftFall.APART, 0.05)
	assert_almost_eq(first.distance_to(third), SoftFall.APART, 0.05)
	assert_gt(second.distance_to(third), 0.2)


func test_out_in_the_corn_they_lie_where_they_fell() -> void:
	var out: Vector3 = Vector3(60.0, 0.4, 40.0)
	assert_eq(_fall.floor_near(out), out)
