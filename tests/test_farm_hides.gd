extends GutTest
## Every hiding place of the farm, those behind the doors of the wardrobes and those underground too: whoever comes out
## stands on free ground, the way there from the seat is clear, the farmer gets there to stand and listen, and nothing of
## the cover in front closes the gap one looks out through.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const FROM: String = "marker_farmer_spawn"
const SOLID: int = 1
## Every place of the map and the wardrobe on the landing.
const PLACES: int = 24
## As near as this his ways lead to where he stands and listens (metres).
const NEAR: float = 0.6
## Nobody can stand in the tunnels, nor in the pit under the truck: one comes out as low as one went in.
const LOW: Array[String] = ["HideUgGaragePit", "HideUgNicheHangar", "HideUgNicheShelter", "HideUgNicheWest"]
## Where his face comes, in front of the gap (metres from the middle of the place).
const FACE: float = 0.8

var _level: Node3D
var _player: Player


func before_all() -> void:
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	(_level.get(&"story") as Node).set_physics_process(false)
	_player = PLAYER.instantiate() as Player
	_player.position = Vector3(0.0, 40.0, 0.0)
	add_child(_player)
	_player.set_physics_process(false)
	await wait_until(func() -> bool: return _gap_to(SteppeKit.marker(_level.get(&"farm") as Node3D, "farmer_patrol_01")) < 1.0, 5.0)


func after_all() -> void:
	_player.free()
	_level.free()


func _places() -> Array[HideSpot]:
	var found: Array[HideSpot] = []
	for node: Node in get_tree().get_nodes_in_group(&"hide_spots"):
		if _level.is_ancestor_of(node):
			found.append(node as HideSpot)
	return found


## How far from this point his way there ends.
func _gap_to(to: Vector3) -> float:
	var map: RID = (_level.get(&"hunters") as FarmHunters).farmer_map
	var way: PackedVector3Array = NavigationServer3D.map_get_path(map, SteppeKit.marker(_level.get(&"farm") as Node3D, FROM), to, true)
	return INF if way.is_empty() else way[way.size() - 1].distance_to(to)


## What a straight line meets of the map, "" for nothing.
func _met(from: Vector3, to: Vector3, but: Array[RID] = []) -> String:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, SOLID, but)
	var hit: Dictionary = _level.get_world_3d().direct_space_state.intersect_ray(ray)
	return "" if hit.is_empty() else "%s at %.2v" % [(hit["collider"] as Node).get_parent().name, hit["position"]]


## The doors of the wardrobe one hides in: they open before whoever comes out.
func _doors_of(spot: HideSpot) -> Array[RID]:
	var doors: Array[RID] = []
	var furniture: Openables = _level.get(&"furniture") as Openables
	if furniture.is_shelter(spot):
		for part: Openables.Part in furniture.parts_of(furniture._shelters[spot]):
			for body: Node in part.node.find_children("*", "StaticBody3D", true, false):
				doors.append((body as StaticBody3D).get_rid())
	return doors


func _has_ground(feet: Vector3) -> bool:
	return _met(feet + Vector3.UP * 0.3, feet + Vector3.DOWN * 0.35) != ""


## As low as somebody crouched.
func _fits_low(feet: Vector3) -> bool:
	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = Stance.CROUCH_HEIGHT
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = SOLID
	query.transform = Transform3D(Basis(), feet + Vector3.UP * (Stance.CROUCH_HEIGHT / 2.0 + 0.05))
	return _level.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## One gets from the seat to the way out: looking straight out, or up first and over what is in front (the edge of a
## trough, crates).
func _is_way_clear(spot: HideSpot) -> bool:
	var eyes: Vector3 = spot.view_position(0)
	var out: Vector3 = spot.exit_position()
	var but: Array[RID] = _doors_of(spot)
	for up: float in [0.0, 0.3, 0.6]:
		var over: Vector3 = eyes + Vector3.UP * up
		if (up == 0.0 or _met(eyes, over, but) == "") and _met(over, Vector3(out.x, over.y, out.z), but) == "":
			return true
	return false


func _check(spot: HideSpot) -> void:
	var called: String = String(spot.name)
	var out: Vector3 = spot.exit_position()
	assert_true(_fits_low(out) if LOW.has(called) else _player.fits_at(out), "%s: a body has room at %.2v" % [called, out])
	assert_false(FreeSpot.is_inside_a_model(_player, out), "%s: nobody comes out inside something" % called)
	assert_true(_has_ground(out), "%s: there is ground under the way out" % called)
	assert_true(_is_way_clear(spot), "%s: the way out is clear, in it stands %s" % [called, _met(spot.view_position(0), out)])
	assert_lt(_gap_to(out), NEAR, "%s: he gets there" % called)


func test_one_gets_out_of_every_place_and_he_gets_to_it() -> void:
	var places: Array[HideSpot] = _places()
	assert_eq(places.size(), PLACES)
	for spot: HideSpot in places:
		_check(spot)


## As high as the eyes: under the table and under the truck he does not get so low, one sees his legs there.
func test_the_gap_before_the_eyes_is_open() -> void:
	for spot: HideSpot in _places():
		var eyes: Vector3 = spot.view_position(0)
		var face: Vector3 = spot.global_position - spot.global_basis.z * FACE
		assert_eq(_met(eyes, Vector3(face.x, eyes.y, face.z), _doors_of(spot)), "", String(spot.name))


## He is three metres tall and slow on a stair, but he goes: no place of the hangar is out of his reach.
func test_he_gets_up_to_the_catwalk() -> void:
	for at: Vector3 in [Vector3(130.1, 4.05, -25.8), Vector3(118.0, 4.05, -26.5), Vector3(129.0, 4.05, -27.0)] as Array[Vector3]:
		assert_lt(_gap_to(at), NEAR, "%.1v" % at)


## Not only on the map of his ways: he goes up the stair between its rails and stands before whoever hides up there.
func test_he_comes_to_the_end_of_the_catwalk_to_listen() -> void:
	var hunters: FarmHunters = _level.get(&"hunters") as FarmHunters
	var farmer: FarmsteadFarmer = hunters.farmer
	var spot: HideSpot = _level.get_node(^"HideHangarCatwalkEnd") as HideSpot
	_player.global_position = spot.exit_position()
	spot._apply_enter(1)
	await wait_seconds(1.5)
	hunters.wake_farmer(Vector3(130.1, 0.1, -15.0))
	await wait_physics_frames(3)
	assert_true(farmer._begin_visit(spot, false))
	await wait_until(func() -> bool: return farmer.visit == null or farmer.visit.step != HideVisit.Step.COME, HideVisit.COME_LIMIT + 1.0)
	assert_not_null(farmer.visit)
	assert_gt(farmer.global_position.y, 3.8, "he is up there")
	assert_lt(farmer.global_position.distance_to(spot.exit_position()), 0.6, "before the place")
	hunters.rest_farmer()
	_player.hiding.reset()
	spot.occupants.clear()


func test_the_hand_finds_the_place_on_its_cover() -> void:
	var covered: int = 0
	for spot: HideSpot in _places():
		var cover: HideCover = spot.get_node_or_null(^"Cover") as HideCover
		if cover == null:
			continue
		covered += 1
		assert_eq(spot.get_node(^"Interactable").get(&"shows"), cover, "%s lights up" % spot.name)
		# Looking at the cover from where one comes out one meets the hiding place, not only the crates.
		var from: Vector3 = spot.exit_position() + Vector3.UP * Stance.STAND_EYE
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, spot.global_transform * Vector3(0.3, 0.5, 0.0), SOLID | spot.collision_layer)
		var hit: Dictionary = _level.get_world_3d().direct_space_state.intersect_ray(ray)
		assert_eq(hit.get("collider"), spot, String(spot.name))
	assert_gt(covered, 12)


## Last: the ways underground open and he learns them.
func test_the_places_underground_too() -> void:
	var under: FarmUnderground = FarmUnderground.current
	under.set_physics_process(false)
	under._go_to(UndergroundRules.Stage.OPEN)
	# The engine puts the new ways into the map in the background: until it has, nobody gets anywhere down there.
	var below: HideSpot = _level.get_node(^"HideUgGaragePit") as HideSpot
	await wait_until(func() -> bool: return _gap_to(below.exit_position()) < NEAR, 30.0)
	var checked: int = 0
	for spot: HideSpot in _places():
		if String(spot.name).begins_with("HideUg"):
			checked += 1
			_check(spot)
	assert_eq(checked, FarmUnderground.HIDES.size())
