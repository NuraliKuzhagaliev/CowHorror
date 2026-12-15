class_name N3Village
extends RefCounted
## The raw graybox of Karaagash (SPEC 3.1): ground, the dirt street, eight plots with a house, a shed, an outhouse and a
## fence, the garage, the dead Moskvich, the shop, the kennels, the road to the post and the forest backdrop. Built in
## code on every peer in the same order (same names), so states and items agree. Boxes only, no art.

const WALL: Color = Color(0.56, 0.5, 0.42)
const WOOD: Color = Color(0.33, 0.23, 0.14)
const FENCE: Color = Color(0.5, 0.38, 0.24)
const ROOF: Color = Color(0.32, 0.26, 0.24)
const DIRT: Color = Color(0.3, 0.25, 0.19)
const GRASS: Color = Color(0.17, 0.21, 0.13)
const METAL: Color = Color(0.35, 0.38, 0.38)
const HEIGHT: float = 2.8
const THICK: float = 0.25
const FENCE_HEIGHT: float = 1.5
const GATE_WIDTH: float = 3.0

## Names of the sheds, in `N3Rules.CANISTER_SHEDS` order (W2, E3, W4).
const CANISTER_SHED_PLOTS: Array[String] = ["W2", "E3", "W4"]


## Builds the whole village into `level`. `team` is the player count (resource counts), `seed_value` picks the shed.
static func build(level: Node3D, seed_value: int, team: int) -> void:
	_ground(level)
	for index: int in N3Rules.PLOT_Z.size():
		_plot(level, -1, index, N3Rules.PLOT_Z[index], team)
		_plot(level, 1, index, N3Rules.PLOT_Z[index], team)
	_garage(level)
	_moskvich(level)
	_shop(level, team)
	_kennels(level)
	_canister(level, seed_value)
	_resources(level, team)
	_points(level)
	_lights(level)
	_forest(level)


## "W2" / "E3": side and plot number of a plot, for node names.
static func plot_name(side: int, index: int) -> String:
	return "%s%d" % ["W" if side < 0 else "E", index + 1]


# ---- ground, road, edges -----------------------------------------------------------------------

static func _ground(level: Node3D) -> void:
	var ground: StaticBody3D = Graybox.box(level, Vector3(700.0, 1.0, 780.0), Vector3(0.0, -0.5, -330.0), GRASS)
	ground.name = "Ground"
	Graybox.strip(level, Vector2(-300.0, N3Rules.ROAD_Z), Vector2(200.0, N3Rules.ROAD_Z), 8.0, Color(0.16, 0.15, 0.13))
	Graybox.strip(level, Vector2(0.0, N3Rules.ROAD_Z), Vector2(0.0, N3Rules.STREET_END_Z), 6.0, DIRT, 0.04)
	for index: int in range(N3Rules.POST_ROAD.size() - 1):
		var a: Vector3 = N3Rules.POST_ROAD[index]
		var b: Vector3 = N3Rules.POST_ROAD[index + 1]
		Graybox.strip(level, Vector2(a.x, a.z), Vector2(b.x, b.z), 6.0, DIRT, 0.04)
	N3Roadside.build(level)
	# Invisible walls around the map, so that nobody walks off the ground.
	for side: Array in [[Vector3(700.0, 6.0, 1.0), Vector3(0.0, 3.0, 60.0)], [Vector3(700.0, 6.0, 1.0), Vector3(0.0, 3.0, -720.0)],
			[Vector3(1.0, 6.0, 780.0), Vector3(-350.0, 3.0, -330.0)], [Vector3(1.0, 6.0, 780.0), Vector3(350.0, 3.0, -330.0)]]:
		var wall: StaticBody3D = Graybox.box(level, side[0] as Vector3, side[1] as Vector3, GRASS)
		wall.name = "Edge%d" % level.get_child_count()
		(wall.get_node(^"Mesh") as Node3D).visible = false


# ---- one plot ---------------------------------------------------------------------------------

static func _plot(level: Node3D, side: int, index: int, z: float, team: int) -> void:
	var tag: String = plot_name(side, index)
	_fence(level, tag, side, z)
	_house(level, tag, side, z)
	_shed(level, tag, side, z)
	_outhouse(level, tag, side, z)
	if tag == "W1" or tag == "E4":
		var cellar: HideSpot = Graybox.hide_spot(level, "CellarLocker_%s" % tag, Vector3(side * 20.0, 0.0, z - 6.0), side * PI / 2.0, Vector3(1.4, 0.6, 1.4), 2, 0.5)
		cellar.colour = Color(0.28, 0.2, 0.12)
	# One lit window in the first plot on the west side: the "far window light" of ARRIVE.
	if tag == "W1":
		var window: OmniLight3D = OmniLight3D.new()
		window.name = "FarWindowLight"
		window.position = Vector3(side * 28.0 + 3.0, 1.6, z + 8.0)
		window.omni_range = 7.0
		window.light_energy = 0.9
		window.light_color = Color(1.0, 0.8, 0.45)
		level.add_child(window)


static func _fence(level: Node3D, tag: String, side: int, z: float) -> void:
	var near: float = side * 12.0
	var far: float = side * 48.0
	var gate: Array[Vector2] = [Vector2(z - GATE_WIDTH / 2.0, z + GATE_WIDTH / 2.0)]
	Graybox.wall_z(level, z - 25.0, z + 25.0, near, gate, FENCE_HEIGHT, 0.15, FENCE)
	Graybox.wall_x(level, minf(near, far), maxf(near, far), z - 25.0, [] as Array[Vector2], FENCE_HEIGHT, 0.15, FENCE)
	Graybox.wall_x(level, minf(near, far), maxf(near, far), z + 25.0, [] as Array[Vector2], FENCE_HEIGHT, 0.15, FENCE)
	# The back fence: solid pieces and one weak board wall (breaks after the escalation, chapter 3).
	Graybox.wall_z(level, z - 25.0, z - 4.0, far, [] as Array[Vector2], FENCE_HEIGHT, 0.15, FENCE)
	Graybox.wall_z(level, z + 4.0, z + 25.0, far, [] as Array[Vector2], FENCE_HEIGHT, 0.15, FENCE)
	var weak: WeakBarrier = WeakBarrier.new()
	weak.name = "BackFence_%s" % tag
	weak.size = Vector3(0.4, FENCE_HEIGHT, 8.0)
	weak.position = Vector3(far, FENCE_HEIGHT / 2.0, z)
	level.add_child(weak)


static func _house(level: Node3D, tag: String, side: int, z: float) -> void:
	var centre: Vector2 = Vector2(side * 28.0, z + 8.0)
	var street_x: float = centre.x - side * 5.0
	var back_x: float = centre.x + side * 5.0
	var door_gap: Array[Vector2] = [Vector2(centre.y - 0.5, centre.y + 0.5)]
	var x0: float = centre.x - 5.0
	var x1: float = centre.x + 5.0
	Graybox.wall_z(level, centre.y - 4.0, centre.y + 4.0, street_x, door_gap, HEIGHT, THICK, WALL)
	Graybox.wall_z(level, centre.y - 4.0, centre.y + 4.0, back_x, [] as Array[Vector2], HEIGHT, THICK, WALL)
	Graybox.wall_x(level, x0, x1, centre.y - 4.0, [] as Array[Vector2], HEIGHT, THICK, WALL)
	Graybox.wall_x(level, x0, x1, centre.y + 4.0, [] as Array[Vector2], HEIGHT, THICK, WALL)
	Graybox.box(level, Vector3(10.6, 0.2, 8.6), Vector3(centre.x, HEIGHT + 0.1, centre.y), ROOF)
	Graybox.visual(level, Vector3(10.0, 0.04, 8.0), Vector3(centre.x, 0.03, centre.y), Color(0.26, 0.2, 0.14))
	Graybox.door(level, "HouseDoor_%s" % tag, Vector3(street_x, 0.0, centre.y + 0.5), 90.0, false)
	# A wardrobe and a bed to hide in, a table, and a drawer that can hold something.
	var inward: float = side * PI / 2.0
	var wardrobe: HideSpot = Graybox.hide_spot(level, "Wardrobe_%s" % tag, Vector3(back_x - side * 0.6, 0.0, centre.y - 2.6), inward, Vector3(0.9, 1.9, 0.9), 1, 1.55)
	wardrobe.colour = WOOD
	var bed: HideSpot = Graybox.hide_spot(level, "BedSpot_%s" % tag, Vector3(centre.x, 0.0, centre.y + 2.6), 0.0, Vector3(1.8, 0.5, 0.9), 1, 0.35)
	bed.colour = Color(0.35, 0.3, 0.3)
	Graybox.box(level, Vector3(1.4, 0.8, 0.9), Vector3(centre.x - side * 1.0, 0.4, centre.y - 2.8), WOOD)
	Graybox.label(level, tag, Vector3(street_x - side * 0.3, 2.4, centre.y + 2.5), 40).rotation.y = -side * PI / 2.0


static func _shed(level: Node3D, tag: String, side: int, z: float) -> void:
	var centre: Vector2 = Vector2(side * 40.0, z - 15.0)
	var street_x: float = centre.x - side * 3.0
	var gap: Array[Vector2] = [Vector2(centre.y - 0.6, centre.y + 0.6)]
	Graybox.wall_z(level, centre.y - 2.5, centre.y + 2.5, street_x, gap, 2.4, 0.2, WOOD)
	Graybox.wall_z(level, centre.y - 2.5, centre.y + 2.5, centre.x + side * 3.0, [] as Array[Vector2], 2.4, 0.2, WOOD)
	Graybox.wall_x(level, centre.x - 3.0, centre.x + 3.0, centre.y - 2.5, [] as Array[Vector2], 2.4, 0.2, WOOD)
	Graybox.wall_x(level, centre.x - 3.0, centre.x + 3.0, centre.y + 2.5, [] as Array[Vector2], 2.4, 0.2, WOOD)
	Graybox.box(level, Vector3(6.4, 0.15, 5.4), Vector3(centre.x, 2.5, centre.y), ROOF)
	Graybox.door(level, "ShedDoor_%s" % tag, Vector3(street_x, 0.0, centre.y + 0.6), 90.0, false)
	var hay: HideSpot = Graybox.hide_spot(level, "HayPile_%s" % tag, Vector3(centre.x + side * 1.6, 0.0, centre.y - 1.0), side * PI / 2.0, Vector3(1.6, 0.9, 1.2), 2, 0.7)
	hay.colour = Color(0.55, 0.45, 0.2)
	# Junk: shelves and crates, so that an empty shed does not look different from the one with the can.
	Graybox.box(level, Vector3(0.5, 1.6, 2.0), Vector3(centre.x + side * 2.6, 0.8, centre.y + 1.0), WOOD)
	Graybox.box(level, Vector3(0.7, 0.6, 0.7), Vector3(centre.x - side * 1.0, 0.3, centre.y + 1.8), WOOD)


static func _outhouse(level: Node3D, tag: String, side: int, z: float) -> void:
	var spot: HideSpot = Graybox.hide_spot(level, "OuthouseLocker_%s" % tag, Vector3(side * 44.0, 0.0, z + 18.0), side * PI / 2.0, Vector3(1.1, 2.0, 1.1), 1, 1.6)
	spot.colour = Color(0.3, 0.24, 0.16)


# ---- the special buildings ---------------------------------------------------------------------

static func _garage(level: Node3D) -> void:
	var c: Vector3 = N3Rules.GARAGE_AT
	var gap: Array[Vector2] = [Vector2(c.z - 1.25, c.z + 1.25)]
	Graybox.wall_z(level, c.z - 2.0, c.z + 2.0, c.x - 3.0, gap, 3.0, 0.25, METAL)
	Graybox.wall_z(level, c.z - 2.0, c.z + 2.0, c.x + 3.0, [] as Array[Vector2], 3.0, 0.25, METAL)
	Graybox.wall_x(level, c.x - 3.0, c.x + 3.0, c.z - 2.0, [] as Array[Vector2], 3.0, 0.25, METAL)
	Graybox.wall_x(level, c.x - 3.0, c.x + 3.0, c.z + 2.0, [] as Array[Vector2], 3.0, 0.25, METAL)
	Graybox.box(level, Vector3(6.6, 0.15, 4.6), Vector3(c.x, 3.1, c.z), ROOF)
	Graybox.box(level, Vector3(3.0, 0.9, 0.6), Vector3(c.x + 1.2, 0.45, c.z - 1.5), WOOD)
	var bench: Vector3 = Vector3(c.x + 1.2, 0.95, c.z - 1.5)
	Graybox.item(level, "Hose", N3Items.data("hose"), bench + Vector3(-0.6, 0.0, 0.0))
	Graybox.item(level, "CanisterEmpty", N3Items.data("canister_empty"), bench + Vector3(0.6, 0.0, 0.0))
	Graybox.label(level, TranslationServer.translate("N3_SIGN_GARAGE"), Vector3(c.x - 3.2, 3.3, c.z), 56).rotation.y = -PI / 2.0
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.name = "GarageLamp"
	lamp.position = Vector3(c.x, 2.8, c.z)
	lamp.omni_range = 6.0
	lamp.light_energy = 0.5
	lamp.light_color = Color(0.8, 0.9, 1.0)
	level.add_child(lamp)


## The dead Moskvich: a rusty box on flat tyres with a siphon point at its filler cap.
static func _moskvich(level: Node3D) -> void:
	var c: Vector3 = N3Rules.MOSKVICH_AT
	var body: StaticBody3D = Graybox.box(level, Vector3(1.7, 1.0, 4.0), c + Vector3(0.0, 0.7, 0.0), Color(0.3, 0.12, 0.08))
	body.name = "Moskvich"
	Graybox.visual(body, Vector3(1.5, 0.7, 2.0), Vector3(0.0, 0.85, 0.0), Color(0.25, 0.1, 0.07))
	# The real siphon point (work package C): hold E for 10 s with the hose and an empty canister; a 6 L canister
	# ("SiphonedCanister") then appears beside the car.
	SiphonPoint.build(level, "MoskvichFiller", c + Vector3(0.95, 0.9, 1.4), c + Vector3(2.0, 0.3, 1.4))


## The shop: locked door, one breakable window, shelves with 2 shells and a battery for everybody.
static func _shop(level: Node3D, team: int) -> void:
	var c: Vector3 = N3Rules.SHOP_AT
	var door_gap: Vector2 = Vector2(c.z - 0.5, c.z + 0.5)
	var window_gap: Vector2 = Vector2(c.z + 1.0, c.z + 2.4)
	Graybox.wall_z(level, c.z - 3.0, c.z + 3.0, c.x - 5.0, [door_gap, window_gap] as Array[Vector2], 3.0, 0.25, WALL)
	Graybox.wall_z(level, c.z - 3.0, c.z + 3.0, c.x + 5.0, [] as Array[Vector2], 3.0, 0.25, WALL)
	Graybox.wall_x(level, c.x - 5.0, c.x + 5.0, c.z - 3.0, [] as Array[Vector2], 3.0, 0.25, WALL)
	Graybox.wall_x(level, c.x - 5.0, c.x + 5.0, c.z + 3.0, [] as Array[Vector2], 3.0, 0.25, WALL)
	Graybox.box(level, Vector3(10.6, 0.2, 6.6), Vector3(c.x, 3.1, c.z), ROOF)
	Graybox.visual(level, Vector3(10.0, 0.04, 6.0), Vector3(c.x, 0.03, c.z), Color(0.3, 0.3, 0.26))
	Graybox.door(level, "ShopDoor", Vector3(c.x - 5.0, 0.0, c.z + 0.5), 90.0, true)
	var pane: ShopWindowPane = ShopWindowPane.new()
	pane.name = "ShopWindow"
	pane.position = Vector3(c.x - 5.0, 1.1, (window_gap.x + window_gap.y) / 2.0)
	Graybox.add_parts(pane, Vector3(0.08, 2.2, window_gap.y - window_gap.x), Color(0.5, 0.7, 0.85))
	level.add_child(pane)
	Graybox.label(level, TranslationServer.translate("N3_SIGN_SHOP"), Vector3(c.x - 5.3, 3.3, c.z), 56).rotation.y = -PI / 2.0
	Graybox.box(level, Vector3(0.5, 1.8, 4.0), Vector3(c.x + 3.0, 0.9, c.z), WOOD)
	Graybox.box(level, Vector3(2.4, 1.0, 0.7), Vector3(c.x - 1.0, 0.5, c.z - 2.4), WOOD)
	Graybox.item(level, "ShopShell0", N3Items.data("shell"), Vector3(c.x - 1.4, 1.15, c.z - 2.4))
	Graybox.item(level, "ShopShell1", N3Items.data("shell"), Vector3(c.x - 0.8, 1.15, c.z - 2.4))
	var shell_names: Array[StringName] = [&"ShopShell0", &"ShopShell1"]
	SearchSpot.build(level, "ShopShelfA", Vector3(0.45, 1.8, 3.6), Vector3(c.x + 3.4, 0.9, c.z), Color(0.4, 0.3, 0.2), shell_names)
	var battery_names: Array[StringName] = []
	for index: int in ResourcePlanner.batteries(N3Rules.CHAPTER, team):
		var item_name: String = "ShopBattery%d" % index
		Graybox.item(level, item_name, load("res://game/items/data/battery.tres") as ItemData, Vector3(c.x + 3.0, 1.0 + index * 0.0, c.z + 1.6 - index * 0.4))
		battery_names.append(StringName(item_name))
	SearchSpot.build(level, "ShopCounter", Vector3(0.8, 1.0, 2.0), Vector3(c.x + 0.5, 0.5, c.z + 1.2), Color(0.45, 0.35, 0.25), battery_names)


static func _kennels(level: Node3D) -> void:
	for tag: String in ["E1", "W2", "E4"]:
		var side: int = 1 if tag.begins_with("E") else -1
		var z: float = N3Rules.PLOT_Z[int(tag.substr(1)) - 1]
		var at: Vector3 = Vector3(side * 17.0, 0.0, z + 18.0)
		Graybox.box(level, Vector3(1.0, 0.9, 1.4), at + Vector3(0.0, 0.45, 0.0), WOOD).name = "Kennel_%s" % tag
		Graybox.visual(level, Vector3(0.05, 0.05, 3.0), at + Vector3(0.0, 0.3, -2.2), Color(0.1, 0.1, 0.1))


## The full 10 L canister stands in the shed the seed picked (SPEC "Fuel A").
static func _canister(level: Node3D, seed_value: int) -> void:
	var shed: Vector3 = N3Rules.CANISTER_SHEDS[N3Rules.canister_shed(seed_value)]
	var side: float = signf(shed.x)
	var made: WorldItem = Graybox.item(level, "FuelCanister", N3Items.data("canister"), Vector3(shed.x + side * 1.0, 0.3, shed.z - 1.0))
	FuelCan.attach(made, N3Rules.CAN_FULL_LITRES)


## Bottles in the drawers of the houses, firecrackers and the hand flare in sheds (ResourcePlanner, M18.5).
static func _resources(level: Node3D, team: int) -> void:
	var bottles: int = ResourcePlanner.bottles(N3Rules.CHAPTER)
	var order: Array[String] = ["W1", "E1", "W2", "E2", "W3", "E3", "W4", "E4"]
	for index: int in bottles:
		var tag: String = order[index % order.size()]
		var side: int = -1 if tag.begins_with("W") else 1
		var z: float = N3Rules.PLOT_Z[int(tag.substr(1)) - 1]
		var item_name: String = "Bottle%d" % index
		var at: Vector3 = Vector3(side * 31.5, 0.95, z + 10.0)
		Graybox.item(level, item_name, load("res://game/items/data/bottle.tres") as ItemData, at)
		var names: Array[StringName] = [StringName(item_name)]
		SearchSpot.build(level, "Drawer%d_%s" % [index, tag], Vector3(0.9, 0.9, 0.6), at - Vector3(0.0, 0.5, 0.0), Color(0.4, 0.3, 0.2), names)
	var crackers: int = ResourcePlanner.firecrackers(N3Rules.CHAPTER, team)
	for index: int in crackers:
		Graybox.item(level, "Firecrackers%d" % index, load("res://game/items/data/firecrackers.tres") as ItemData, Vector3(-37.0 + index * 0.4, 1.0, -39.0))
	for index: int in ResourcePlanner.hand_flares(N3Rules.CHAPTER):
		Graybox.item(level, "HandFlare%d" % index, load("res://game/items/data/hand_flare.tres") as ItemData, Vector3(37.0, 1.0, -55.0 + index * 0.4))


## Patrol points (the street every 40 m, every yard) and backstage points (the fields 80 m beyond the plots).
static func _points(level: Node3D) -> void:
	var z: float = -20.0
	while z >= N3Rules.STREET_END_Z + 10.0:
		Graybox.marker(level, Vector3(0.0, 0.0, z), &"patrol_points")
		z -= 40.0
	for plot_z: float in N3Rules.PLOT_Z:
		for side: int in [-1, 1]:
			Graybox.marker(level, Vector3(side * 30.0, 0.0, plot_z - 5.0), &"patrol_points")
			Graybox.marker(level, Vector3(side * 130.0, 0.0, plot_z), &"backstage_points")


## A few dim yard lamps along the street; the village is mostly dark.
static func _lights(level: Node3D) -> void:
	for index: int in 4:
		var z: float = -30.0 - index * 90.0
		Graybox.box(level, Vector3(0.2, 4.0, 0.2), Vector3(4.0, 2.0, z), WOOD)
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.name = "StreetLamp%d" % index
		lamp.position = Vector3(4.0, 4.0, z)
		lamp.omni_range = 11.0
		lamp.light_energy = 0.55
		lamp.light_color = Color(1.0, 0.85, 0.55)
		level.add_child(lamp)


## Backdrop trees behind the post (x 40..200, z -600 and further), the edge of the forest.
static func _forest(level: Node3D) -> void:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 303
	for index: int in 36:
		var at: Vector3 = Vector3(random.randf_range(40.0, 200.0), 0.0, random.randf_range(-690.0, -600.0))
		if absf(at.x - N3Rules.TRAILHEAD_AT.x) < 10.0 and at.z > -660.0:
			continue
		var height: float = random.randf_range(7.0, 11.0)
		var tree: StaticBody3D = Graybox.box(level, Vector3(0.6, height, 0.6), at + Vector3(0.0, height / 2.0, 0.0), Color(0.12, 0.1, 0.07))
		tree.name = "Tree%d" % index
		Graybox.visual(tree, Vector3(3.0, 3.5, 3.0), Vector3(0.0, height / 2.0 - 1.0, 0.0), Color(0.05, 0.1, 0.06))


## A shop window: tap with anything in the hands to smash it (20 m of noise), then the way in is open.
class ShopWindowPane:
	extends StaticBody3D

	signal smashed

	const NOISE: float = 20.0

	var is_broken: bool = false
	var _interactable: Interactable


	func _ready() -> void:
		collision_layer = 1
		add_to_group(&"stateful")
		_interactable = Graybox.add_interactable(self, "N3_PROMPT_BREAK")
		_interactable.interacted.connect(_on_interacted)
		multiplayer.peer_connected.connect(_send_state)


	func _on_interacted(player: Player) -> void:
		if not multiplayer.is_server() or is_broken:
			return
		if player.inventory.held_item() == null and player.inventory.model.slots.is_empty():
			player.show_message("N3_MSG_NEED_ITEM")
			return
		_apply_broken.rpc(true)
		NoiseSystem.report(global_position, NOISE, NoiseSystem.Kind.DOOR, player.get_multiplayer_authority())
		smashed.emit()


	func get_state() -> Dictionary:
		return {"broken": is_broken}


	func set_state(state: Dictionary) -> void:
		if multiplayer.is_server():
			_apply_broken.rpc(str(state.get("broken", false)) == "true")


	@rpc("authority", "call_local", "reliable")
	func _apply_broken(value: bool) -> void:
		if value and not is_broken:
			Sfx.play_at(self, "glass_break", global_position, 3.0, 1.0, 45.0)
		is_broken = value
		visible = not value
		collision_layer = 0 if value else 1


	func _send_state(peer_id: int) -> void:
		if multiplayer.is_server() and is_broken:
			_apply_broken.rpc_id(peer_id, true)
