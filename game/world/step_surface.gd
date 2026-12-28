class_name StepSurface
extends RefCounted
## What is under a shoe: asphalt, dry grass, iron, boards. Every floor of the artist's maps is marked once when the map is
## put into the world (RiversideKit.two_sided_collision), by the names he gave his meshes; the ground of the farm and of
## the steppe, one mesh of many materials, asks a grid (StepGrid). Players, the farmer and everybody else who walks ask
## the same table, on every peer: so a floor sounds the same under all of them, and the same board always creaks.
## The mark is `step`: the older `surface` mark slows cars down and stays theirs.

const META: StringName = &"step"
const GRID_META: StringName = &"step_grid"
## The ground asks the grid of its map.
const MAP: StringName = &"map"
const FARM_GRID: String = "res://assets/surfaces/ground_farm.tres"
const STEPPE_GRID: String = "res://assets/surfaces/ground_steppe.tres"
## The kinds in the order of the grids' numbers.
const GRID: Array[StringName] = [&"grass", &"mud", &"soil", &"gravel", &"hay", &"concrete"]
const DEFAULT: StringName = &"concrete"
## Mesh name (in lower case, * for anything) -> what it is. The first that fits.
const FLOORS: Array[Array] = [
	["env_farm_ground*", MAP], ["env_loc03_ground_*", MAP],
	["env_seg0?_ground_grass*", &"grass"], ["env_seg0?_far_*grass*", &"grass"],
	["*_ground_sand*", &"gravel"], ["env_loc03_rocks*", &"gravel"], ["env_seg02_road_old*", &"gravel"], ["bridge2_rubble*", &"gravel"],
	["bridge2_hill_road*", &"gravel"],
	["env_farm_offroad_track*", &"soil"], ["env_farm_gate_track*", &"soil"],
	["farm_hangar_catwalk*", &"metal"], ["farm_hangar_stairs*", &"metal"], ["farm_hangar_machinery*", &"metal"], ["*heatpipe-*", &"metal"],
	["farm_combine*", &"metal"], ["ug_cover_hangar_pit*", &"metal"], ["env_loc03_guardrail*", &"metal"],
	["farm_hangar_bales*", &"hay"], ["farm_hayloft*", &"hay"], ["*haystack*", &"hay"],
	["farm_house*", &"wood"], ["openable_*", &"wood"], ["ug_cover_*", &"wood"], ["farm_shelter*", &"wood"], ["bridge_strip_*", &"wood"],
	["farm_underground*", &"earth"],
]
## A kind without recordings of its own: whose it takes, and how much lower it plays.
const SOUNDS_LIKE: Dictionary[StringName, StringName] = {&"mud": &"grass", &"soil": &"grass", &"earth": &"grass"}
const LOWER: Dictionary[StringName, float] = {&"mud": 0.82, &"soil": 0.88, &"earth": 0.8}

## Loose boards: one cell in so many of a wooden floor (metres across, a floor's height). Which ones is their place's own
## matter: the same on every peer, on every visit.
const BOARD: float = 0.9
const STOREY: float = 1.5
const LOOSE_ONE_IN: int = 7
## A board is heard this far under a crouched step, a step and a run (metres), by whoever walks on it.
const CREAK_CROUCHED: float = 3.0
const CREAK_WALKING: float = 9.0
const CREAK_RUNNING: float = 15.0


## Marks the floors of a model by the names of its meshes. A body with a mark already keeps it.
static func tag(model: Node) -> void:
	for node: Node in model.find_children("*", "StaticBody3D", true, false):
		if node.has_meta(META):
			continue
		var kind: StringName = kind_of(String(node.name))
		if kind == &"" and node.get_parent() != null:
			kind = kind_of(String(node.get_parent().name))
		if kind == &"":
			continue
		mark(node, kind, STEPPE_GRID if (String(node.name) + String(node.get_parent().name)).to_lower().contains("loc03") else FARM_GRID)


## Marks one floor. A MAP floor lies as its model lies: the grid is asked in its own space.
static func mark(body: Node, kind: StringName, grid: String = "") -> void:
	body.set_meta(META, kind)
	if kind == MAP:
		body.set_meta(GRID_META, load(grid) as StepGrid)


## What a mesh of this name is made of, or &"" for one that says nothing.
static func kind_of(mesh_name: String) -> StringName:
	var plain: String = mesh_name.to_lower()
	for row: Array in FLOORS:
		if plain.match(row[0] as String):
			return row[1]
	return &""


## The kind of floor a ray has hit (a dictionary of intersect_ray): one of SURFACES of FootstepBank, or &"mud", &"soil",
## &"earth".
static func under(hit: Dictionary) -> StringName:
	return at(hit.get("collider") as Node, hit.get("position", Vector3.ZERO) as Vector3)


static func at(floor_body: Node, point: Vector3) -> StringName:
	if floor_body == null:
		return DEFAULT
	if not floor_body.has_meta(META):
		var known: StringName = floor_body.get_meta(&"surface", DEFAULT)
		return known if FootstepBank.SURFACES.has(known) else DEFAULT
	var kind: StringName = floor_body.get_meta(META)
	if kind != MAP:
		return kind
	var grid: StepGrid = floor_body.get_meta(GRID_META) as StepGrid
	var number: int = grid.at((floor_body as Node3D).global_transform.affine_inverse() * point) if grid != null else StepGrid.NOTHING
	# Off the grid lies the open steppe.
	return GRID[number] if number < GRID.size() else &"grass"


## Whose recordings a kind plays, and how much lower.
static func sound(kind: StringName) -> StringName:
	return SOUNDS_LIKE.get(kind, kind)


static func pitch(kind: StringName) -> float:
	return LOWER.get(kind, 1.0)


## Whether the board at this place of a wooden floor is loose.
static func is_loose_board(kind: StringName, at_point: Vector3) -> bool:
	if kind != &"wood":
		return false
	# A hair above the boards, so that a floor at the seam of two storeys is always the same one.
	var cell: Vector3i = Vector3i(floori(at_point.x / BOARD), floori((at_point.y + 0.3) / STOREY), floori(at_point.z / BOARD))
	return posmod(hash(cell), LOOSE_ONE_IN) == 0
