class_name FarmLarder
extends Node3D
## What is worth taking in the chests and cupboards that were empty: six things for one player, two more for each further one, as the fridge has
## it (FridgeStore). They lie where one has to lift a lid for them; what lay on the farm before (FarmSupplies) stays.

const NODE_NAME: String = "FarmLarder"
## Node name -> [item id, the mark it lies at], for one player and then for each further one.
const SHARES: Array[Dictionary] = [
	{
		"TorchAtticTrunk": [&"flashlight", "loot_house_attic_trunk_01"], "WaterFreezer": [&"water", "loot_house_freezer_03"],
		"BarFarTrunk": [&"chocolate", "loot_house_far_trunk_02"], "BottleBarnBox": [&"bottle", "loot_barn_box_01"],
		"EnergyGarageCupboard": [&"energy_drink", "loot_garage_bench_01"], "BottleSlaughterLocker": [&"bottle", "loot_slaughter_locker_01"],
	},
	{"WaterSink": [&"water", "loot_house_sink_l_01"], "BarHallDrawer": [&"chocolate", "loot_house_hall_a1_01"]},
	{"EnergyHangarDrawer": [&"energy_drink", "loot_hangar_bench_a1_01"], "SodaBuffet": [&"soda", "loot_house_buffet_01"]},
	{"WaterSmokeBench": [&"water", "loot_house_bench_01"], "BarRuinTrunk": [&"chocolate", "loot_house_ruin_trunk_01"]},
]
## More is laid in only while nobody is this near to any of it (metres).
const UNSEEN_FROM: float = 6.0
const LOOK_EVERY: float = 1.0

## Every peer: what lies there, by name, and for how many players.
var items: Dictionary[String, WorldItem] = {}
var filled_for: int = 1

var _look_in: float = LOOK_EVERY


## On every peer, in the level's _ready(), after the furniture.
static func create(level: Node3D, furniture: Openables) -> FarmLarder:
	var made: FarmLarder = FarmLarder.new()
	made.name = NODE_NAME
	level.add_child(made)
	for share: Dictionary in SHARES:
		for called: String in share:
			var item: WorldItem = StartKit.WORLD_ITEM.instantiate() as WorldItem
			item.name = called
			item.data = ItemCatalog.data((share[called] as Array)[0] as StringName)
			made.items[called] = item
			made.add_child(item)
			furniture.stow(item, (share[called] as Array)[1] as String)
			# The first share is there from the start; the host lets the others out when there is somebody for them.
			item.set_dormant(share != SHARES[0])
	return made


func _ready() -> void:
	add_to_group(&"stateful")
	multiplayer.peer_connected.connect(func(peer: int) -> void:
		if multiplayer.is_server():
			_apply_filled.rpc_id(peer, filled_for))


func _physics_process(delta: float) -> void:
	_look_in -= delta
	if _look_in <= 0.0 and multiplayer.is_server():
		_look_in = LOOK_EVERY
		_fill(Graybox.players(get_tree()))


## Host: one more share for each of them; what was there once stays when somebody leaves.
func _fill(team: Array[Player]) -> void:
	var wanted: int = clampi(team.size(), 1, SHARES.size())
	if wanted > filled_for and not team.any(_is_by_what_comes.bind(wanted)):
		_apply_filled.rpc(wanted)


func _is_by_what_comes(player: Player, wanted: int) -> bool:
	for index: int in range(filled_for, wanted):
		for called: String in SHARES[index]:
			if items[called].global_position.distance_to(player.global_position) < UNSEEN_FROM:
				return true
	return false


@rpc("authority", "call_local", "reliable")
func _apply_filled(players: int) -> void:
	filled_for = clampi(players, 1, SHARES.size())
	for index: int in range(1, SHARES.size()):
		for called: String in SHARES[index]:
			items[called].set_dormant(index >= filled_for)


func get_state() -> Dictionary:
	return {"filled_for": filled_for}


## Host only. What the team has been given since stays.
func set_state(state: Dictionary) -> void:
	var saved: Variant = state.get("filled_for")
	if multiplayer.is_server() and (saved is int or saved is float) and is_finite(float(saved)) and int(saved) > filled_for:
		_apply_filled.rpc(int(saved))
