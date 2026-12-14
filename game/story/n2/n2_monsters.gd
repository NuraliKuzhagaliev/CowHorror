class_name N2Monsters
extends Node
## The monsters of chapter 2: the farmer (a real hunter on his own navigation map, from the reveal until the cow kills
## him) and the cow (a puppet, `N2Cow`, never a hunter here). The farmer's map is baked from the farm's solid geometry
## with his own margins (a 1 m door is open to him). Zones: the whole compound, the cellar excluded.

const NAV_GROUP: StringName = &"farm_nav"
const FARMER_ZONES: Array[StringName] = [&"house", &"yard", &"barn", &"sheds", &"gate"]
const REST_AT: Vector3 = Vector3(28.0, 0.05, -40.5)

var farmer: FarmFarmer
var cow: N2Cow
var farmer_filmable: Filmable
var farmer_map: RID
var farmer_region: NavigationRegion3D

var _level: Node3D


func build(level: Node3D, builder: GrayBuilder) -> void:
	_level = level
	builder.statics.add_to_group(NAV_GROUP)
	farmer_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(farmer_map, 0.25)
	NavigationServer3D.map_set_cell_height(farmer_map, 0.25)
	NavigationServer3D.map_set_active(farmer_map, true)
	farmer_region = _make_region()
	farmer = FarmFarmer.new()
	farmer.name = "Farmer"
	farmer.nav_map = farmer_map
	farmer.zones = FARMER_ZONES
	farmer.leashed = false
	farmer.position = REST_AT
	level.add_child(farmer)
	farmer_filmable = Filmable.new()
	farmer_filmable.name = "FilmableFarmer"
	farmer_filmable.category = Filmable.Category.FARMER
	farmer_filmable.height = 2.5
	farmer_filmable.position.y = 1.25
	farmer_filmable.active = false
	farmer.add_child(farmer_filmable)
	cow = N2Cow.new()
	cow.name = "Zorka"
	cow.position = Vector3(N2Rules.COW_ENTRY.x, 0.0, N2Rules.COW_ENTRY.z - 20.0)
	level.add_child(cow)


func _exit_tree() -> void:
	if farmer_map.is_valid():
		NavigationServer3D.free_rid(farmer_map)


func _make_region() -> NavigationRegion3D:
	var mesh: NavigationMesh = NavigationMesh.new()
	mesh.agent_radius = 0.25
	mesh.agent_height = 2.0
	mesh.cell_size = 0.25
	mesh.cell_height = 0.25
	mesh.agent_max_climb = 0.25
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = 1
	mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	mesh.geometry_source_group_name = NAV_GROUP
	var region: NavigationRegion3D = NavigationRegion3D.new()
	region.name = "FarmerNav"
	region.navigation_mesh = mesh
	add_child(region)
	region.set_navigation_map(farmer_map)
	region.bake_navigation_mesh(false)
	return region


## Host: he wakes at `at` (every peer shows him) and hunts by his own AI.
func wake_farmer(at: Vector3) -> void:
	if not multiplayer.is_server():
		return
	farmer.process_mode = Node.PROCESS_MODE_INHERIT
	farmer.rotation = Vector3.ZERO
	farmer.activate(at)
	farmer_filmable.active = true


## Host: he is gone (a checkpoint from before the reveal, or he is dead and removed).
func rest_farmer() -> void:
	if not multiplayer.is_server():
		return
	farmer.process_mode = Node.PROCESS_MODE_INHERIT
	farmer.rotation = Vector3.ZERO
	farmer.deactivate()
	farmer_filmable.active = false
	cow.hide_now()


func farmer_is_awake() -> bool:
	return farmer.is_active and farmer.process_mode != Node.PROCESS_MODE_DISABLED
