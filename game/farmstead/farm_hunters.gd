class_name FarmHunters
extends Node
## Who hunts on the farm: the farmer inside the fence (on a navigation mesh baked from the artist's solid geometry when
## the level is built) and Zorka in the corn round it. She is not seen from the yard, but her bell is heard going along
## the fence (`CowVoice.ghost`); whoever walks too far into the corn hears it stop and is run down and killed
## (docs/story/SCRIPT_2026-12-16.md). The host decides.

## Host: somebody stands in the strip where the corn begins to rustle.
signal corn_warned(player: Player)

const NAV_GROUP: StringName = &"farmstead_nav"
## The yard with the fence (he does not leave it), down to the floor of the basement and of the ways underground.
const NAV_BOX: AABB = AABB(Vector3(-1.0, -3.6, -111.0), Vector3(142.0, 11.1, 113.0))
## Fine enough to leave a way through the 1.1 m doors of the house; he stoops through its breaches (1.9 m high).
## An eighth is exact in binary: the bake neither rounds nor warns.
const NAV_CELL: float = 0.125
const NAV_HEIGHT: float = 1.75
## Once he crawls (`rebake`): the crawls underground are 1.1 m high, and on a slope the mesh loses a cell or two.
const NAV_HEIGHT_CRAWLING: float = 0.875
## Below this a player is under the ground, whatever grows above.
const UNDER_THE_CORN: float = -1.0
## The kerbs of the cowshed are 0.48 m: he steps over them, but a mesh that climbs so much leads him over hay and stair
## sides too. For the bake alone a lower step lies along each of them.
const KERB_STEPS: Array[AABB] = [AABB(Vector3(36.05, -0.2, -37.0), Vector3(1.1, 0.46, 30.8)), AABB(Vector3(38.75, -0.2, -37.0), Vector3(1.1, 0.46, 30.8))]
## Ways too narrow for the bake that he does fit through (x, z): the gap between the workbench of the cowshed and the
## stall beside it, where the belt lies. They must touch the baked mesh at one end.
const NARROW_WAYS: Array[Rect2] = [Rect2(39.9, -5.7, 3.6, 0.2)]
const NARROW_WAY_Y: float = 0.125
## The stair to the catwalk of the hangar: between its rails the baked mesh breaks off for three steps.
const CATWALK_STAIR: Array[Vector3] = [Vector3(130.125, 0.75, -18.95), Vector3(130.125, 2.2, -21.4)]
## Where he is out of the world until the story wakes him.
const REST_AT: Vector3 = Vector3(15.3, 0.05, -66.0)
## Two more places where he fits and the bake finds no way: the west stair to the same catwalk, and the corner behind the
## hangar's tank. Without them one is out of his reach there for good.
const TIGHT_WAYS: Dictionary[Vector3, Vector3] = {
	Vector3(103.8, 0.1, -17.9): Vector3(103.8, 4.1, -25.8), Vector3(123.8, 0.1, -6.6): Vector3(124.4, 0.1, -6.6),
}
const HOUSE_POINTS: Array[String] = ["marker_bedroom_door", "marker_cellar_hatch", "marker_house_main_door"]
## His rounds on this map: the artist's rows of markers and the zone each belongs to.
const ROUNDS: Dictionary[String, StringName] = {
	"farmer_patrol_": &"yard", "farmer_house_patrol_f1_": &"house", "farmer_house_patrol_f2_": &"house",
	"farmer_hangar_patrol_": &"hangar", "marker_passage_house_cowshed": &"yard", "farmer_ug_patrol_": &"under",
}
## From the leaves of the garage gate to the mesh on either side of them.
const GATE_STEP: float = 0.9
const GATE_MARK: String = "marker_gate_ram_center"
## Beside the pit under the truck: once the tunnels are open there is no floor in the middle.
const GATE_ASIDE: float = 1.6
const COW_SPEED: float = 13.0
const CATCH_REACH: float = 1.7
## She comes out of the corn about this far from the player, where nobody sees her, and gives up after so many seconds.
const COMES_FROM: Array[float] = [22.0, 18.0, 27.0, 33.0, 40.0]
## Between two rows the eye reaches far: along them only so many metres of corn (and the dark) hide her, across them a few
## rows are enough. The rows lie along one of the map's axes. The stalks are so high.
const CORN_HIDES: float = 20.0
const CORN_HIDES_ACROSS: float = 4.0
const CORN_HEIGHT: float = 2.3
## Unseen she walks in the corn this far outside the fence strip, at this pace, along the side where the team is and so
## far to either side of it before she turns round.
const PROWL_OUT: float = 6.0
const PROWL_SPEED: float = 2.2
const PROWL_SPAN: float = 45.0
const PROWL_LOOK_EVERY: float = 2.0
const CHARGE_LIMIT: float = 9.0
## A run set by the rule of the gap (`hunt_down`) is not given up in the open, only after this long; she comes from at
## least this far off when no unseen place in the corn is left.
const HUNT_LIMIT: float = 14.0
const HUNT_FROM: float = 16.0
## Between two searches for a place for her, and after a run that came to nothing.
const LOOK_AGAIN: float = 0.25
const CHARGE_REST: float = 4.0
const AFTER_KILL: float = 16.0
const WARN_EVERY: float = 12.0

var farmer: FarmsteadFarmer
var cow: N1Zorka
## How she comes and goes: never in anybody's view.
var stage: CowStage
var farmer_map: RID
var region: NavigationRegion3D
var _bakes: int = 0
var _farm: Node3D
var _truck_at: Vector3
var _garage_way: NavigationLink3D

## Host: who has been inside the fence (by peer). Whoever has not is still on the way in through the field.
var _came_in: Dictionary[int, bool] = {}

var _prey: Player
## The prey was given to her by the rule of the gap: no safe ground for it, a longer run.
var _relentless: bool = false
var _charge: float = 0.0
var _after_kill: float = 0.0
var _warn_in: float = 0.0
var _rest: float = 0.0
## Her way round the farm, in metres along the ring, and which way she goes.
var _prowled: float = 0.0
var _prowl_way: float = 1.0
## The place on the ring nearest to the team, looked up now and then.
var _prowl_by: float = -1.0
var _prowl_look: float = 0.0


static func create(level: Node3D, farm: Node3D, truck_at: Vector3) -> FarmHunters:
	var hunters: FarmHunters = FarmHunters.new()
	hunters.name = "Hunters"
	level.add_child(hunters)
	hunters._bake(farm, truck_at)
	hunters._mark(level, farm)
	hunters._build(level, farm)
	return hunters


func _ready() -> void:
	multiplayer.peer_connected.connect(func(peer_id: int) -> void:
		if multiplayer.is_server() and cow != null:
			_show_cow.rpc_id(peer_id, cow.visible, cow.global_position, cow.rotation.y)
			cow._apply_leg_length.rpc_id(peer_id, cow.leg_length))


func _exit_tree() -> void:
	if farmer_map.is_valid():
		NavigationServer3D.free_rid(farmer_map)


func _bake(farm: Node3D, truck_at: Vector3) -> void:
	_farm = farm
	_truck_at = truck_at
	for child: Node in farm.get_children():
		if child is Node3D and not child is Door:
			child.add_to_group(NAV_GROUP)
	farmer_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(farmer_map, NAV_CELL)
	NavigationServer3D.map_set_cell_height(farmer_map, NAV_CELL)
	NavigationServer3D.map_set_merge_rasterizer_cell_scale(farmer_map, 0.1)
	NavigationServer3D.map_set_active(farmer_map, true)
	region = NavigationRegion3D.new()
	region.name = "FarmerNav"
	add_child(region)
	region.set_navigation_map(farmer_map)
	_bake_into_region(NAV_HEIGHT, [])
	for way: Rect2 in NARROW_WAYS:
		_add_way(way)
	_add_link("CatwalkStair", CATWALK_STAIR[0], CATWALK_STAIR[1])
	var gate_at: Vector3 = SteppeKit.marker(farm, GATE_MARK)
	_garage_way = _add_link("GarageWay", gate_at + Vector3(-GATE_STEP, 0.1, GATE_ASIDE), gate_at + Vector3(GATE_STEP, 0.1, GATE_ASIDE))
	_garage_way.enabled = false
	for from: Vector3 in TIGHT_WAYS:
		_add_link("TightWay%d" % from.x, from, TIGHT_WAYS[from])


func _add_link(called: String, from: Vector3, to: Vector3) -> NavigationLink3D:
	var link: NavigationLink3D = NavigationLink3D.new()
	link.name = called
	link.start_position = from
	link.end_position = to
	add_child(link)
	link.set_navigation_map(farmer_map)
	return link


## Host: the ways underground are open (`crawls`) or shut again. He knows them from now on and creeps under what is a
## metre high; `gone` are the pieces of the map that no longer stand in his way (the baker does not see that a shape is
## switched off). It takes a third of a second in the background: the picture would freeze for it. Until then he goes by the
## old map.
func rebake(crawls: bool, gone: Array[StaticBody3D]) -> void:
	var open: Array[StaticBody3D] = []
	if crawls:
		open = gone
	_bake_into_region(NAV_HEIGHT_CRAWLING if crawls else NAV_HEIGHT, open, true)


## The doors stay out of the mesh (he opens them) and the truck is an obstacle where it stands. While the team rides from
## the steppe into this level the first baking runs in the background too: he sleeps for a long time yet.
func _bake_into_region(height: float, gone: Array[StaticBody3D], in_the_background: bool = false) -> void:
	_bakes += 1
	var mine: int = _bakes
	var only_for_the_bake: Array[StaticBody3D] = [_bake_box(_farm, AABB(_truck_at - Vector3(2.7, 0.0, 1.3), Vector3(5.4, 2.0, 2.6)))]
	# The garage is baked with its gate shut; `_garage_way` leads through once it is broken.
	only_for_the_bake.append(_bake_box(_farm, AABB(SteppeKit.marker(_farm, GATE_MARK) - Vector3(0.2, 0.2, 2.5), Vector3(0.4, 2.8, 5.0))))
	for step: AABB in KERB_STEPS:
		only_for_the_bake.append(_bake_box(_farm, step))
	var layers: PackedInt32Array = []
	for body: StaticBody3D in gone:
		layers.append(body.collision_layer)
		body.collision_layer = 0
	var mesh: NavigationMesh = NavigationMesh.new()
	mesh.agent_radius = NAV_CELL * 3.0
	mesh.agent_height = height
	mesh.cell_size = NAV_CELL
	mesh.cell_height = NAV_CELL
	mesh.agent_max_climb = NAV_CELL * 3.0
	mesh.agent_max_slope = 50.0
	mesh.filter_baking_aabb = NAV_BOX
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = 1
	mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	mesh.geometry_source_group_name = NAV_GROUP
	var source: NavigationMeshSourceGeometryData3D = NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, self)
	for index: int in gone.size():
		gone[index].collision_layer = layers[index]
	for body: StaticBody3D in only_for_the_bake:
		body.free()
	if not in_the_background and not SeamlessCut.is_crossing:
		NavigationServer3D.bake_from_source_geometry_data(mesh, source)
		region.navigation_mesh = mesh
		return
	NavigationServer3D.bake_from_source_geometry_data_async(mesh, source, _on_baked.bind(mesh, mine))


## A later bake (`rebake`, a checkpoint) counts, not an earlier one that is ready after it.
func _on_baked(mesh: NavigationMesh, number: int) -> void:
	if number == _bakes and is_instance_valid(region):
		region.navigation_mesh = mesh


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


## Whether he can go through the big gate of the garage (it is broken) or has to take the back door.
func open_garage_way(open: bool) -> void:
	if _garage_way.enabled != open:
		_garage_way.enabled = open


func _mark(level: Node3D, farm: Node3D) -> void:
	for row: String in ROUNDS:
		for at: Vector3 in SteppeKit.markers(farm, row):
			_point(level, FarmFarmer.POINTS, at, ROUNDS[row])
	for mark: String in HOUSE_POINTS:
		_point(level, FarmFarmer.POINTS, SteppeKit.marker(farm, mark), &"house")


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
	farmer.zones = [&"yard", &"house", &"hangar"] as Array[StringName]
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
	stage = CowStage.new(cow, func(shown: bool, at: Vector3, yaw: float) -> void: _show_cow.rpc(shown, at, yaw))
	stage.cover = hidden_by_corn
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
	farmer.day.parts = parts


# ---- the corn ---------------------------------------------------------------------------------------------

## Host: the ground this one stands on. On the way in the field before the fence is not hers yet: whoever stays there too
## long is the business of `FarmGapRule`.
func corn_for(player: Player) -> FarmsteadRules.Corn:
	if player.global_position.y < UNDER_THE_CORN:
		return FarmsteadRules.Corn.SAFE
	var at: Vector2 = Vector2(player.global_position.x, player.global_position.z)
	if FarmFence.YARD.has_point(at):
		_came_in[player.get_multiplayer_authority()] = true
	elif FarmsteadRules.is_on_the_way_in(at) and not _came_in.has(player.get_multiplayer_authority()):
		return FarmsteadRules.Corn.SAFE
	return FarmsteadRules.corn_at(player.global_position)


## Host: one step of the guard round the farm. `is_exempt` tells who is not hers (in a cage, in the truck).
func tick(delta: float, team: Array[Player], is_exempt: Callable) -> void:
	_warn_in = maxf(_warn_in - delta, 0.0)
	_rest = maxf(_rest - delta, 0.0)
	stage.tick(delta, team)
	_prowl(delta, team)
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
		match corn_for(player):
			FarmsteadRules.Corn.WARNING:
				if _warn_in <= 0.0:
					_warn_in = WARN_EVERY
					corn_warned.emit(player)
			FarmsteadRules.Corn.DEADLY:
				if _rest <= 0.0 and _come_for(player, team):
					return


## Host: she comes for this one wherever they stand (the 60 s rule at the gap, `FarmGapRule`): out of the corn where
## nobody sees her if there is such a place, else from behind them; she does not give up on open ground. False while
## she is busy with somebody else.
func hunt_down(player: Player, team: Array[Player]) -> bool:
	if _prey != null or player == null or player.is_dead:
		return false
	# Over the last body she does not wait: the next one who stayed outside is hers too.
	_after_kill = 0.0
	if not stage.is_there():
		var at: Vector3 = _out_of_the_corn(player, team)
		if not at.is_finite():
			var back: Vector3 = player.global_basis.z * Vector3(1.0, 0.0, 1.0)
			at = stage.ground_at(player.global_position + back.normalized() * HUNT_FROM)
		if not at.is_finite():
			return false
		stage.cut_to(at, player.global_position)
	stage.let_go()
	cow.voice.speak(&"cow_roar")
	_prey = player
	_charge = 0.0
	_relentless = true
	return true


func is_hunting() -> bool:
	return _prey != null


## Who she runs after now (null: nobody).
func prey() -> Player:
	return _prey


## Host: the run set by the rule of the gap is over (they got through): she goes back into the corn.
func call_off() -> void:
	if _relentless:
		_rest = CHARGE_REST
		_leave()


## False while there is no place for her that nobody sees (the next tick asks again).
func _come_for(player: Player, team: Array[Player]) -> bool:
	if not stage.is_there():
		var at: Vector3 = _out_of_the_corn(player, team)
		if not at.is_finite():
			_rest = LOOK_AGAIN
			return false
		stage.cut_to(at, player.global_position)
	stage.let_go()
	_prey = player
	_charge = 0.0
	return true


## From the corn beside or beyond the player, so that she comes at the player and not from the yard.
func _out_of_the_corn(player: Player, team: Array[Player]) -> Vector3:
	var middle: Vector2 = FarmsteadRules.SAFE.get_center()
	var outwards: Vector3 = ((player.global_position - Vector3(middle.x, 0.0, middle.y)) * Vector3(1.0, 0.0, 1.0)).normalized()
	for distance: float in COMES_FROM:
		for turn: float in [PI / 2.0, -PI / 2.0, 1.1, -1.1, 2.0, -2.0, 2.36, -2.36, 0.6, -0.6, 0.0]:
			var at: Vector3 = stage.ground_at(player.global_position + outwards.rotated(Vector3.UP, turn) * distance)
			if not at.is_finite() or FarmsteadRules.corn_at(at) == FarmsteadRules.Corn.SAFE or stage.is_watched(team, at):
				continue
			# Not from behind the walls at the edge of the map.
			if stage.is_walkable(player.global_position, at):
				return at
	return Vector3.INF


## Whether the corn round the yard stands between an eye and a point: enough of the line runs through it below its tops.
static func hidden_by_corn(eye: Vector3, point: Vector3) -> bool:
	var length: float = eye.distance_to(point)
	var through: float = 0.0
	var steps: int = maxi(ceili(length), 1)
	var slant: float = minf(absf(point.x - eye.x), absf(point.z - eye.z)) / maxf(length, 0.01)
	for step: int in steps:
		var at: Vector3 = eye.lerp(point, (step + 0.5) / steps)
		if at.y < CORN_HEIGHT and FarmsteadRules.corn_at(at) != FarmsteadRules.Corn.SAFE:
			through += length / steps
	return through >= CORN_HIDES or through * slant >= CORN_HIDES_ACROSS


## Nobody sees her, everybody hears her: she goes to and fro in the corn along the side of the farm the team is on.
func _prowl(delta: float, team: Array[Player]) -> void:
	if stage.is_there() or _prey != null:
		cow.voice.ghost = Vector3.INF
		return
	# When his tune breaks off she stands still in the corn, and so does her bell.
	if farmer.is_active and farmer.has_fallen_silent():
		cow.voice.ghost = Vector3.INF
		return
	var ring: Rect2 = FarmsteadRules.WARNING.grow(PROWL_OUT)
	_prowl_look -= delta
	if _prowl_look <= 0.0:
		_prowl_look = PROWL_LOOK_EVERY
		var middle: Vector3 = Vector3.ZERO
		for player: Player in team:
			middle += player.global_position / team.size()
		var first: bool = _prowl_by < 0.0
		_prowl_by = ring_distance(ring, Vector2(middle.x, middle.z))
		if first:
			_prowled = wrapf(_prowl_by - PROWL_SPAN, 0.0, ring_length(ring))
	var away: float = wrapf(_prowled - _prowl_by, -ring_length(ring) / 2.0, ring_length(ring) / 2.0)
	if absf(away) > PROWL_SPAN:
		_prowl_way = -signf(away)
	_prowled = wrapf(_prowled + _prowl_way * PROWL_SPEED * delta, 0.0, ring_length(ring))
	var at: Vector2 = ring_point(ring, _prowled)
	cow.voice.ghost = Vector3(at.x, 0.3, at.y)


static func ring_length(ring: Rect2) -> float:
	return 2.0 * (ring.size.x + ring.size.y)


## The point so many metres along the edge of `ring`, from its first corner.
static func ring_point(ring: Rect2, along: float) -> Vector2:
	if along < ring.size.x:
		return ring.position + Vector2(along, 0.0)
	along -= ring.size.x
	if along < ring.size.y:
		return ring.position + Vector2(ring.size.x, along)
	along -= ring.size.y
	if along < ring.size.x:
		return ring.end - Vector2(along, 0.0)
	return ring.position + Vector2(0.0, ring.size.y - (along - ring.size.x))


## How far along the edge the point nearest to `to` lies (to the metre).
static func ring_distance(ring: Rect2, to: Vector2) -> float:
	var best: float = 0.0
	for along: int in int(ring_length(ring)):
		if ring_point(ring, along).distance_squared_to(to) < ring_point(ring, best).distance_squared_to(to):
			best = along
	return best


func _run_down(delta: float) -> void:
	_charge += delta
	var safe: bool = not _relentless and FarmsteadRules.corn_at(_prey.global_position) == FarmsteadRules.Corn.SAFE \
		if is_instance_valid(_prey) else true
	if not is_instance_valid(_prey) or _prey.is_dead or _charge >= (HUNT_LIMIT if _relentless else CHARGE_LIMIT) or safe:
		_rest = CHARGE_REST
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
		_relentless = false
		_after_kill = AFTER_KILL


func _leave() -> void:
	_prey = null
	_relentless = false
	_after_kill = 0.0
	stage.leave()


## Host: a checkpoint was loaded (behind a black screen).
func reset() -> void:
	_came_in.clear()
	_warn_in = 0.0
	_rest = 0.0
	_leave()
	stage.cut()


@rpc("authority", "call_local", "reliable")
func _show_cow(shown: bool, at: Vector3, yaw: float) -> void:
	cow.visible = shown
	cow.is_kept_hidden = not shown
	cow.collision_layer = 1 << 3 if shown else 0
	if not multiplayer.is_server():
		cow.snap_to(at, yaw)
