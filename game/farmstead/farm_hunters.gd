class_name FarmHunters
extends Node
## Who hunts on the farm: the farmer inside the fence (on a navigation mesh baked from the artist's solid geometry when
## the level is built) and Zorka in the corn round it. She is not seen from the yard; whoever walks too far into the
## corn is run down and killed (docs/story/SCRIPT_2026-12-16.md). The host decides.

## Host: somebody stands in the strip where the corn begins to rustle.
signal corn_warned(player: Player)

const NAV_GROUP: StringName = &"farmstead_nav"
## The yard with the fence; he does not leave it.
const NAV_BOX: AABB = AABB(Vector3(-1.0, -2.5, -111.0), Vector3(142.0, 10.0, 113.0))
## Fine enough to leave a way through the 1.1 m doors of the house; he stoops through its breaches (1.9 m high).
## An eighth is exact in binary: the bake neither rounds nor warns.
const NAV_CELL: float = 0.125
const NAV_HEIGHT: float = 1.75
## The kerbs of the cowshed are 0.48 m: he steps over them, but a mesh that climbs so much leads him over hay and stair
## sides too. For the bake alone a lower step lies along each of them.
const KERB_STEPS: Array[AABB] = [AABB(Vector3(36.05, -0.2, -37.0), Vector3(1.1, 0.46, 30.8)), AABB(Vector3(38.75, -0.2, -37.0), Vector3(1.1, 0.46, 30.8))]
## Ways too narrow for the bake that he does fit through (x, z): the gap between the workbench of the cowshed and the
## stall beside it, where the belt lies. They must touch the baked mesh at one end.
const NARROW_WAYS: Array[Rect2] = [Rect2(39.9, -5.7, 3.6, 0.2)]
const NARROW_WAY_Y: float = 0.125
## Where he is out of the world until the story wakes him.
const REST_AT: Vector3 = Vector3(15.3, 0.05, -66.0)
const HOUSE_POINTS: Array[String] = ["marker_bedroom_door", "marker_cellar_hatch", "marker_house_main_door"]
const BACKSTAGE_MARKS: Array[String] = ["farmer_patrol_05", "farmer_patrol_07", "farmer_patrol_09", "farmer_patrol_13"]
const COW_SPEED: float = 13.0
const CATCH_REACH: float = 1.7
## She comes out of the corn this far from the player and gives up after so many seconds.
const COMES_FROM: float = 22.0
const CHARGE_LIMIT: float = 9.0
const AFTER_KILL: float = 16.0
const WARN_EVERY: float = 12.0

var farmer: FarmsteadFarmer
var cow: N1Zorka
var farmer_map: RID
var region: NavigationRegion3D

var _prey: Player
var _charge: float = 0.0
var _after_kill: float = 0.0
var _warn_in: float = 0.0


static func create(level: Node3D, farm: Node3D, truck_at: Vector3) -> FarmHunters:
	var hunters: FarmHunters = FarmHunters.new()
	hunters.name = "Hunters"
	level.add_child(hunters)
	hunters._bake(farm, truck_at)
	hunters._mark(level, farm)
	hunters._build(level, farm)
	return hunters


func _exit_tree() -> void:
	if farmer_map.is_valid():
		NavigationServer3D.free_rid(farmer_map)


## The doors stay out of the mesh (he opens them) and the truck is an obstacle where it stands.
func _bake(farm: Node3D, truck_at: Vector3) -> void:
	for child: Node in farm.get_children():
		if child is Node3D and not child is Door:
			child.add_to_group(NAV_GROUP)
	var only_for_the_bake: Array[StaticBody3D] = [_bake_box(farm, AABB(truck_at - Vector3(2.7, 0.0, 1.3), Vector3(5.4, 2.0, 2.6)))]
	for step: AABB in KERB_STEPS:
		only_for_the_bake.append(_bake_box(farm, step))
	farmer_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(farmer_map, NAV_CELL)
	NavigationServer3D.map_set_cell_height(farmer_map, NAV_CELL)
	NavigationServer3D.map_set_merge_rasterizer_cell_scale(farmer_map, 0.1)
	NavigationServer3D.map_set_active(farmer_map, true)
	var mesh: NavigationMesh = NavigationMesh.new()
	mesh.agent_radius = NAV_CELL * 3.0
	mesh.agent_height = NAV_HEIGHT
	mesh.cell_size = NAV_CELL
	mesh.cell_height = NAV_CELL
	mesh.agent_max_climb = NAV_CELL * 3.0
	mesh.agent_max_slope = 50.0
	mesh.filter_baking_aabb = NAV_BOX
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = 1
	mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	mesh.geometry_source_group_name = NAV_GROUP
	region = NavigationRegion3D.new()
	region.name = "FarmerNav"
	region.navigation_mesh = mesh
	add_child(region)
	region.set_navigation_map(farmer_map)
	region.bake_navigation_mesh(false)
	for body: StaticBody3D in only_for_the_bake:
		body.free()
	for way: Rect2 in NARROW_WAYS:
		_add_way(way)


func _bake_box(farm: Node3D, space: AABB) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = space.size
	shape.shape = box
	body.add_child(shape)
	farm.add_child(body)
	body.global_position = space.get_center()
	body.add_to_group(NAV_GROUP)
	return body


func _add_way(way: Rect2) -> void:
	var strip: NavigationMesh = NavigationMesh.new()
	strip.cell_size = NAV_CELL
	strip.cell_height = NAV_CELL
	strip.vertices = PackedVector3Array([
		Vector3(way.position.x, NARROW_WAY_Y, way.position.y), Vector3(way.end.x, NARROW_WAY_Y, way.position.y),
		Vector3(way.end.x, NARROW_WAY_Y, way.end.y), Vector3(way.position.x, NARROW_WAY_Y, way.end.y),
	])
	strip.add_polygon(PackedInt32Array([0, 1, 2, 3]))
	var part: NavigationRegion3D = NavigationRegion3D.new()
	part.navigation_mesh = strip
	add_child(part)
	part.set_navigation_map(farmer_map)


func _mark(level: Node3D, farm: Node3D) -> void:
	for at: Vector3 in SteppeKit.markers(farm, "farmer_patrol_"):
		_point(level, FarmFarmer.POINTS, at, &"yard")
	for mark: String in HOUSE_POINTS:
		_point(level, FarmFarmer.POINTS, SteppeKit.marker(farm, mark), &"house")
	for mark: String in BACKSTAGE_MARKS:
		_point(level, FarmFarmer.BACKSTAGE, SteppeKit.marker(farm, mark), &"yard")


func _point(level: Node3D, group: StringName, at: Vector3, zone: StringName) -> void:
	var point: Marker3D = Marker3D.new()
	point.position = at
	point.set_meta(&"zone", zone)
	point.add_to_group(group)
	level.add_child(point)


func _build(level: Node3D, farm: Node3D) -> void:
	farmer = FarmsteadFarmer.new()
	farmer.name = "Farmer"
	farmer.nav_map = farmer_map
	farmer.zones = [&"yard", &"house"] as Array[StringName]
	farmer.leashed = false
	farmer.position = REST_AT
	level.add_child(farmer)
	cow = N1Zorka.new()
	cow.name = "Zorka"
	cow.position = SteppeKit.marker(farm, "it_corn_spawn_01")
	cow.visible = false
	cow.collision_layer = 0
	level.add_child(cow)
	_show_cow(false, cow.position, 0.0)
	for body: Node in [farmer, cow]:
		for label: Node in body.find_children("*", "Label3D", true, false):
			(label as Label3D).visible = false


# ---- the farmer -------------------------------------------------------------------------------------------

## Host: he is there and walks his round.
func wake_farmer(at: Vector3) -> void:
	if multiplayer.is_server():
		farmer.activate(at)


func rest_farmer() -> void:
	if multiplayer.is_server():
		farmer.deactivate()


## Host: how watchful he is now (after every part that goes into the truck).
func tune(parts: int) -> void:
	farmer.hum_every = FarmsteadRules.by_parts(FarmsteadRules.WHISTLE_EVERY, parts)


# ---- the corn ---------------------------------------------------------------------------------------------

## Host: one step of the guard round the farm. `is_exempt` tells who is not hers (in a cage, in the truck).
func tick(delta: float, team: Array[Player], is_exempt: Callable) -> void:
	_warn_in = maxf(_warn_in - delta, 0.0)
	if _after_kill > 0.0:
		_after_kill -= delta
		if _after_kill <= 0.0:
			_leave()
		return
	if _prey != null:
		_run_down(delta)
		return
	for player: Player in team:
		if bool(is_exempt.call(player)):
			continue
		match FarmsteadRules.corn_at(player.global_position):
			FarmsteadRules.Corn.WARNING:
				if _warn_in <= 0.0:
					_warn_in = WARN_EVERY
					corn_warned.emit(player)
			FarmsteadRules.Corn.DEADLY:
				_come_for(player)
				return


func _come_for(player: Player) -> void:
	_prey = player
	_charge = 0.0
	# From the corn farther out, so that she comes at the player and not from the yard.
	var outwards: Vector3 = (player.global_position - Vector3(FarmsteadRules.SAFE.get_center().x, 0.0, FarmsteadRules.SAFE.get_center().y))
	outwards.y = 0.0
	var side: Vector3 = outwards.normalized().cross(Vector3.UP)
	var at: Vector3 = player.global_position + side * COMES_FROM
	at.y = player.global_position.y + 0.3
	var towards: Vector3 = player.global_position - at
	cow.place(at, atan2(-towards.x, -towards.z))
	_show_cow.rpc(true, at, cow.rotation.y)


func _run_down(delta: float) -> void:
	_charge += delta
	if not is_instance_valid(_prey) or _prey.is_dead or _charge >= CHARGE_LIMIT \
			or FarmsteadRules.corn_at(_prey.global_position) == FarmsteadRules.Corn.SAFE:
		_leave()
		return
	cow.drive_to(_prey.global_position, COW_SPEED)
	var apart: Vector3 = _prey.global_position - cow.global_position
	if Vector2(apart.x, apart.z).length() < CATCH_REACH:
		cow.hold()
		if KillDirector.current != null:
			cow.set_combat(true, false)
		cow.catch_player(_prey)
		_prey = null
		_after_kill = AFTER_KILL


func _leave() -> void:
	_prey = null
	_after_kill = 0.0
	cow.set_combat(false, false)
	cow.go_away()
	_show_cow.rpc(false, cow.global_position, cow.rotation.y)


## Host: a checkpoint was loaded.
func reset() -> void:
	_warn_in = 0.0
	_leave()


@rpc("authority", "call_local", "reliable")
func _show_cow(shown: bool, at: Vector3, yaw: float) -> void:
	cow.visible = shown
	cow.is_kept_hidden = not shown
	cow.collision_layer = 1 << 3 if shown else 0
	if not multiplayer.is_server():
		cow.global_position = at
		cow.rotation.y = yaw
