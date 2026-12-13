class_name FarmMonsters
extends Node
## The two monsters of the farm and their navigation (docs/chapters/ch4_mechanics.md section 5).
## Zorka and the farmer each walk on a navigation map of their own, baked from the same geometry with
## their own margins: hers (0.7 m) keeps her out of every 1 m door, his (0.25 m) lets him through them.
## The zones each may patrol follow the story (Ch4Rules), and the checkpoint restore puts them back.

const NAV_GROUP: StringName = &"farm_nav"
const ZORKA_START: Vector3 = Vector3(26.0, 0.0, 16.0)
const FARMER_DEN: Vector3 = Vector3(28.0, -3.95, -51.0)
const FARMER_HOUSE: Vector3 = Vector3(31.0, 0.05, -33.0)
const AWAKE_DELAY: float = 5.0
const ZONE_EVERY: float = 1.0

var zorka: FarmZorka
var farmer: FarmFarmer
var zorka_region: NavigationRegion3D
var farmer_region: NavigationRegion3D

var _progress: Ch4Progress
var _zorka_map: RID
var _farmer_map: RID
var _power_clock: float = 0.0
var _zone_clock: float = 0.0


func build(builder: GrayBuilder, progress: Ch4Progress) -> void:
	_progress = progress
	builder.statics.add_to_group(NAV_GROUP)
	_zorka_map = _make_map(0.35)
	_farmer_map = _make_map(0.25)
	zorka_region = _make_region("ZorkaNav", _zorka_map, 0.35, 0.7)
	farmer_region = _make_region("FarmerNav", _farmer_map, 0.25, 0.25)
	zorka = FarmZorka.new()
	zorka.name = "Zorka"
	zorka.nav_map = _zorka_map
	zorka.position = ZORKA_START
	builder.root.add_child(zorka)
	farmer = FarmFarmer.new()
	farmer.name = "Farmer"
	farmer.nav_map = _farmer_map
	farmer.position = FARMER_DEN
	builder.root.add_child(farmer)
	progress.restored.connect(_on_restored)


func _exit_tree() -> void:
	for map: RID in [_zorka_map, _farmer_map]:
		if map.is_valid():
			NavigationServer3D.free_rid(map)


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	if _progress.has(&"power"):
		_power_clock += delta
	_zone_clock -= delta
	if _zone_clock <= 0.0:
		_zone_clock = ZONE_EVERY
		update_zones()


## Host only: which zones each monster may use right now.
func update_zones() -> void:
	var awake: bool = _progress.has(&"power") and _power_clock >= AWAKE_DELAY
	zorka.zones = Ch4Rules.zorka_zones(_progress.elapsed, awake)
	farmer.zones = Ch4Rules.farmer_zones(_progress.has(&"reveal"), awake, _player_in_cellar())
	farmer.leashed = not awake


func _player_in_cellar() -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var spot: Vector3 = (node as Node3D).global_position
		if spot.y < -2.0 and FarmFarmer.HOUSE_BOX.has_point(spot):
			return true
	return false


## The farmer turns to a place (the hoist, a noise he must go and look at).
func alert_farmer(at: Vector3) -> void:
	if multiplayer.is_server() and farmer.is_active and not farmer.is_hunting():
		farmer._goal = at
		farmer._enter(Zorka.State.ALERT, Zorka.ALERT_SECONDS)


## Host only: a checkpoint was put back. Zorka starts in the yard again; the farmer is where the story has him.
func _on_restored() -> void:
	_power_clock = AWAKE_DELAY if _progress.has(&"power") else 0.0
	zorka.global_position = ZORKA_START
	zorka.velocity = Vector3.ZERO
	zorka.visible = true
	zorka.collision_layer = 1 << 3
	zorka._enter(Zorka.State.PATROL, 0.0)
	update_zones()
	if _progress.has(&"reveal"):
		farmer.activate(FARMER_HOUSE)
	else:
		farmer.deactivate()


func _make_map(cell: float) -> RID:
	var map: RID = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(map, cell)
	NavigationServer3D.map_set_cell_height(map, 0.25)
	NavigationServer3D.map_set_active(map, true)
	return map


## Bakes the farm's solid geometry into a mesh for an agent of this radius and puts it on its own map.
func _make_region(region_name: String, map: RID, cell: float, radius: float) -> NavigationRegion3D:
	var mesh: NavigationMesh = NavigationMesh.new()
	mesh.agent_radius = radius
	mesh.agent_height = 2.0
	mesh.cell_size = cell
	mesh.cell_height = 0.25
	mesh.agent_max_climb = 0.25
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = 1
	mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	mesh.geometry_source_group_name = NAV_GROUP
	var region: NavigationRegion3D = NavigationRegion3D.new()
	region.name = region_name
	region.navigation_mesh = mesh
	add_child(region)
	region.set_navigation_map(map)
	region.bake_navigation_mesh(false)
	return region
