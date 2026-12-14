class_name N1Shop
extends Node3D
## The little shop of the petrol station, its storeroom and the dead Moskvich (docs/story/NEW_MECHANICS.md M7.1, M18.5):
## the walls and shelves are graybox boxes, the things on them are ordinary WorldItems that stay shut away in a
## `SearchSpot` until somebody searches it. Everything is built deterministically on every peer in `_ready()`.

const BATTERY: ItemData = preload("res://game/items/data/battery.tres")
const BOTTLE: ItemData = preload("res://game/items/data/bottle.tres")
const MATCHES: ItemData = preload("res://game/items/data/matches.tres")
const HAND_FLARE: ItemData = preload("res://game/items/data/hand_flare.tres")
const WALL: Color = Color(0.45, 0.42, 0.36)
const SHELF: Color = Color(0.36, 0.28, 0.2)
const DOOR_GAP: Vector2 = Vector2(-950.5, -949.5)

## The players of the team (1-4): how many spare batteries lie on the shelf.
var team: int = 1
var drawer: SearchSpot
var map_note: NoteSheet
var spots: Dictionary[StringName, SearchSpot] = {}
var register: StoryProp
var fridge: StoryProp

var _shop_door: Door
var _store_door: Door


## The shop, built under `parent` for a team of `players`.
static func build(parent: Node, players: int) -> N1Shop:
	var made: N1Shop = N1Shop.new()
	made.name = "Shop"
	made.team = ResourcePlanner.team(players)
	parent.add_child(made)
	return made


func _ready() -> void:
	_build_shell()
	_build_furniture()
	_build_search_spots()
	_build_moskvich()


func _process(_delta: float) -> void:
	# The map lies in the drawer until it is searched (every peer reads the same replicated flag).
	var shown: bool = drawer != null and drawer.searched
	if map_note != null and map_note.visible != shown:
		map_note.visible = shown
		map_note.collision_layer = 1 if shown else 0


func _build_shell() -> void:
	var low: Vector2 = N1Rules.SHOP_MIN
	var high: Vector2 = N1Rules.SHOP_MAX
	var height: float = N1Rules.SHOP_HEIGHT
	Graybox.wall_z(self, low.y, high.y, low.x, [DOOR_GAP], height, 0.3, WALL)
	Graybox.wall_z(self, low.y, high.y, high.x, [], height, 0.3, WALL)
	Graybox.wall_x(self, low.x, high.x, low.y, [], height, 0.3, WALL)
	Graybox.wall_x(self, low.x, high.x, high.y, [], height, 0.3, WALL)
	# The storeroom: a wall across the east end with a 1 m door.
	Graybox.wall_z(self, low.y, high.y, N1Rules.STOREROOM_X, [DOOR_GAP], height, 0.2, WALL)
	Graybox.box(self, Vector3(high.x - low.x + 0.6, 0.3, high.y - low.y + 0.6), Vector3((low.x + high.x) / 2.0, height + 0.15, (low.y + high.y) / 2.0), Color(0.2, 0.19, 0.18))
	Graybox.visual(self, Vector3(12.0, 0.02, 8.0), Vector3((low.x + high.x) / 2.0, 0.01, (low.y + high.y) / 2.0), Color(0.22, 0.2, 0.17))
	_shop_door = Graybox.door(self, "ShopDoor", Vector3(low.x, 0.0, DOOR_GAP.y), 90.0, false)
	_store_door = Graybox.door(self, "StoreDoor", Vector3(N1Rules.STOREROOM_X, 0.0, DOOR_GAP.y), 90.0, false)
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.name = "ShopLamp"
	lamp.position = Vector3(58.0, 2.6, -950.0)
	lamp.omni_range = 9.0
	lamp.light_energy = 0.9
	lamp.light_color = Color(0.9, 0.8, 0.55)
	add_child(lamp)
	var store_lamp: OmniLight3D = OmniLight3D.new()
	store_lamp.name = "StoreLamp"
	store_lamp.position = Vector3(64.0, 2.6, -950.0)
	store_lamp.omni_range = 6.0
	store_lamp.light_energy = 0.6
	store_lamp.light_color = Color(0.85, 0.75, 0.5)
	add_child(store_lamp)


func _build_furniture() -> void:
	# The counter (north-south, the shop's till side), the dead fridge and the register.
	Graybox.box(self, Vector3(0.7, 1.0, 3.6), Vector3(57.4, 0.5, -951.6), SHELF)
	register = _prop("Register", Vector3(0.45, 0.3, 0.4), Vector3(57.4, 1.15, -952.4), Color(0.2, 0.2, 0.22), "N1_PROMPT_REGISTER")
	register.bark_id = "N1_BARK_REGISTER"
	fridge = _prop("Fridge", Vector3(0.8, 1.8, 0.7), Vector3(55.2, 0.9, -953.3), Color(0.75, 0.75, 0.72), "PROMPT_OPEN")
	fridge.bark_id = "N1_BARK_FRIDGE"
	Graybox.label(self, tr("N1_SIGN_SHOP"), Vector3(53.7, 2.6, -950.0), 60).rotation.y = -PI / 2.0


func _prop(node_name: String, size: Vector3, at: Vector3, colour: Color, prompt: String) -> StoryProp:
	var prop: StoryProp = StoryProp.new()
	prop.name = node_name
	prop.prompt_key = prompt
	prop.position = at
	prop.collision_layer = 1
	Graybox.add_parts(prop, size, colour)
	add_child(prop)
	return prop


## Shelves with the shop's things; the counter drawer holds the map; the storeroom shelf one bottle.
func _build_search_spots() -> void:
	var batteries: Array[StringName] = []
	for index: int in ResourcePlanner.batteries(1, team):
		var battery_name: StringName = StringName("Battery%d" % index)
		_item(String(battery_name), BATTERY, Vector3(56.2 + 0.25 * index, 1.5, -946.8))
		batteries.append(battery_name)
	_spot(&"Shelf1", Vector3(56.2, 0.6, -946.8), batteries)
	var bottles: Array[StringName] = []
	for index: int in 2:
		var bottle_name: StringName = StringName("ShelfBottle%d" % index)
		_item(String(bottle_name), BOTTLE, Vector3(58.7 + 0.3 * index, 1.5, -946.8))
		bottles.append(bottle_name)
	_spot(&"Shelf2", Vector3(58.7, 0.6, -946.8), bottles)
	_item("Matches", MATCHES, Vector3(60.6, 1.45, -946.8))
	_item("ShopFlare", HAND_FLARE, Vector3(60.9, 1.45, -946.8))
	_spot(&"Shelf3", Vector3(60.9, 0.6, -946.8), [&"Matches", &"ShopFlare"])
	drawer = _spot(&"Drawer", Vector3(57.4, 0.9, -950.4), [], Vector3(0.5, 0.2, 0.6))
	map_note = NoteSheet.new()
	map_note.name = "MapNote"
	map_note.title_key = "N1_DOC_MAP_TITLE"
	map_note.text_key = "N1_DOC_MAP_TEXT"
	map_note.position = Vector3(57.4, 1.05, -949.6)
	Graybox.add_parts(map_note, Vector3(0.3, 0.03, 0.4), Color(0.9, 0.88, 0.75))
	Graybox.add_interactable(map_note, "PROMPT_READ")
	map_note.visible = false
	map_note.collision_layer = 0
	add_child(map_note)
	_item("StoreBottle", BOTTLE, Vector3(64.2, 1.5, -953.2))
	_spot(&"StoreShelf", Vector3(64.2, 0.6, -953.2), [&"StoreBottle"])


func _build_moskvich() -> void:
	var at: Vector3 = N1Rules.MOSKVICH
	var body: StaticBody3D = Graybox.box(self, Vector3(1.7, 0.9, 4.1), at + Vector3(0.0, 0.65, 0.0), Color(0.34, 0.2, 0.16))
	body.name = "MoskvichBody"
	Graybox.visual(body, Vector3(1.5, 0.6, 2.0), Vector3(0.0, 0.7, -0.2), Color(0.2, 0.2, 0.22))
	for x: float in [-0.8, 0.8]:
		for z: float in [-1.3, 1.3]:
			Graybox.visual(body, Vector3(0.2, 0.55, 0.55), Vector3(x, -0.4, z), Color(0.05, 0.05, 0.05))
	_item("TrunkBottle", BOTTLE, at + Vector3(0.0, 1.4, 1.7))
	_spot(&"Trunk", at + Vector3(0.0, 1.0, 1.85), [&"TrunkBottle"], Vector3(1.2, 0.2, 0.5))


func _item(node_name: String, data: ItemData, at: Vector3) -> WorldItem:
	return Graybox.item(self, node_name, data, at)


func _spot(spot_name: StringName, at: Vector3, items: Array[StringName], size: Vector3 = Vector3(1.6, 1.2, 0.5)) -> SearchSpot:
	var made: SearchSpot = SearchSpot.build(self, String(spot_name), size, at, SHELF, items)
	spots[spot_name] = made
	return made
