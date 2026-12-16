extends Node3D
## The artist's two riverside locations to walk and ride through, before the story is moved onto them.
## Location 1 ends at a wall across the bike path; riding up to it cuts (the artist's planned cut) to the
## start of location 2, about a kilometre further along the same frame.

const BIKE_COUNT: int = 4
## World z past which location 1 is over (its end wall stands just beyond).
const CUT_Z: float = 22.0
## The cut only looks at this band of z, so nobody in location 2 (far negative z) sets it off.
const CUT_BAND: float = 200.0
const CUT_COOLDOWN: float = 4.0
const MSG_CUT: String = "MSG_MAP_CUT"
## Night as in the artist's demo scene.
const SKY: Color = Color(0.039, 0.051, 0.078)
const AMBIENT: Color = Color(0.11, 0.133, 0.188)
const FOG: Color = Color(0.078, 0.102, 0.141)

var spawn_point: Vector3 = RiversideKit.SPAWN + Vector3(0.0, 0.4, 0.0)

var _quiet: float = 1.0


func _ready() -> void:
	RiversideKit.place(self)
	RiversideKit.place_far(self)
	_build_bikes()
	_build_night()
	MapBounds.add_to(self, preload("res://levels/riverside_road/bounds.tres"))


## The n-th place in a single file on the path at the start of location 2.
static func far_spot(index: int) -> Vector3:
	var first: Vector3 = RiversideKit.to_world(RiversideKit.FAR_SPAWN_LOCAL)
	return first + Vector3(0.0, 0.3, -1.6 * float(index))


static func is_past_the_end(at: Vector3) -> bool:
	return at.z < CUT_Z and at.z > CUT_Z - CUT_BAND


func _physics_process(delta: float) -> void:
	_quiet = maxf(_quiet - delta, 0.0)
	if _quiet > 0.0 or not multiplayer.is_server():
		return
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and not player.is_dead and is_past_the_end(player.global_position):
			cut_to_far()
			return


## Host: the whole team and every bike go to the start of location 2.
func cut_to_far() -> void:
	_quiet = CUT_COOLDOWN
	var riding: Array[int] = []
	var index: int = 0
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		var ride: Vehicle = node as Vehicle
		if ride == null or not is_ancestor_of(ride):
			continue
		riding.append_array(ride.occupants)
		ride.return_to(far_spot(index))
		ride.rotation.y = 0.0
		index += 1
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player == null or player.is_dead:
			continue
		var peer: int = player.get_multiplayer_authority()
		if not riding.has(peer):
			player.respawn.rpc_id(peer, far_spot(index) + Vector3(1.0, 0.0, 0.0))
			index += 1
		player.show_message(MSG_CUT)


func _build_bikes() -> void:
	for index: int in BIKE_COUNT:
		var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
		bike.name = "Bike%d" % index
		bike.position = Vector3(-20.9 - 0.2 * index, 0.1, spawn_point.z - 2.0 - 1.5 * index)
		bike.rotation.y = RiversideKit.SPAWN_YAW
		add_child(bike)
		var lamp: SpotLight3D = SpotLight3D.new()
		lamp.name = "Lamp"
		lamp.position = Vector3(0.0, 1.0, -0.8)
		lamp.spot_range = 28.0
		lamp.spot_angle = 38.0
		lamp.light_energy = 2.2
		lamp.light_color = Color(1.0, 0.95, 0.8)
		bike.add_child(lamp)


func _build_night() -> void:
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = AMBIENT
	environment.ambient_light_energy = 0.35
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = FOG
	environment.fog_density = 0.02
	environment.volumetric_fog_enabled = true
	environment.volumetric_fog_density = 0.035
	environment.volumetric_fog_albedo = Color(0.54, 0.576, 0.65)
	environment.volumetric_fog_length = 80.0
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var moon: DirectionalLight3D = DirectionalLight3D.new()
	moon.name = "Moon"
	moon.rotation_degrees = Vector3(-55.0, -140.0, 0.0)
	moon.light_color = Color(0.56, 0.64, 0.84)
	moon.light_energy = 0.08
	add_child(moon)
