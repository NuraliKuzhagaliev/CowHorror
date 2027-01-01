class_name FridgeStore
extends Node3D
## The fridge of the farmer's kitchen: the best food and drink of the house stands on its shelves, and more of it the more of them there
## are. It stands open, its lamp shines cold on the boards and its compressor hums, so that it is found from the door of the kitchen; when the last
## lamps of the house go out (`FarmDusk`), it goes dark and still as well. What lies in it is ordinary (WorldItem, Openables).

const NODE_NAME: String = "FridgeStore"
const FURNITURE: String = "house_fridge"
const BODY: String = "openable_house_fridge"
## Where the floors of the three shelves are, in the fridge's own space (x from the hinge, z out of its door is 0).
const TOP: float = 0.918
const MIDDLE: float = 0.518
const BOTTOM: float = 0.122
## Node name -> [item id, the point it stands on], for one player and then for each further one. The soda of FarmSupplies is there as well.
## The empty bottle has had his milk in it ("MILK GONE AGAIN"): thrown, it draws him away like the others.
const SHARES: Array[Dictionary] = [
	{
		"FridgeWater": [&"water", Vector3(0.18, TOP, -0.2)], "FridgeEnergy": [&"energy_drink", Vector3(0.38, TOP, -0.18)],
		"FridgeKurt": [&"kurt", Vector3(0.56, TOP, -0.22)], "FridgeBar": [&"chocolate", Vector3(0.44, MIDDLE, -0.17)],
		"FridgeMilkBottle": [&"bottle", Vector3(0.6, MIDDLE, -0.2)],
	},
	{"FridgeWater2": [&"water", Vector3(0.29, TOP, -0.4)], "FridgeKurt2": [&"kurt", Vector3(0.26, BOTTOM, -0.18)]},
	{"FridgeEnergy2": [&"energy_drink", Vector3(0.5, TOP, -0.42)], "FridgeBar2": [&"chocolate", Vector3(0.5, BOTTOM, -0.16)]},
	{"FridgeWater3": [&"water", Vector3(0.13, MIDDLE, -0.2)], "FridgeSoda2": [&"soda", Vector3(0.37, BOTTOM, -0.17)]},
]
const SODA: String = "SodaFridge"
const MARK: String = "loot_house_fridge_%s"

## More is laid in only while nobody of them is this near (metres).
const UNSEEN_FROM: float = 12.0
const LOOK_EVERY: float = 1.0

## The lamp of the kitchen hangs on the same wire.
const WIRE: String = "farm_house_bulb_kitchen"
const COLD: Color = Color(0.7, 0.87, 1.0)
## On the shelves: from over the door, in and down, so that none of it comes out through the roof and the sides.
const LAMP_AT: Vector3 = Vector3(0.35, 1.47, 0.04)
const LAMP_TO: Vector3 = Vector3(0.35, 0.75, -0.5)
const LAMP_RANGE: float = 1.9
const LAMP_ANGLE: float = 52.0
const LAMP_ENERGY: float = 1.5
## What falls out of it on the boards: from the back of the shelves, down and out.
const BEAM_AT: Vector3 = Vector3(0.35, 1.3, -0.45)
const BEAM_TO: Vector3 = Vector3(0.5, 0.0, 1.0)
const BEAM_RANGE: float = 4.2
const BEAM_ANGLE: float = 44.0
const BEAM_ENERGY: float = 3.4
const FADES_FROM: float = 26.0
## Open less than this its lamp is out (a share of the door's way).
const LIT_FROM: float = 0.06
const HUM: String = "res://assets/audio/sfx/scares/fridge_hum_2_loop.ogg"
const STOPS: String = "res://assets/audio/sfx/scares/fridge_stop_2.ogg"
const HUM_DB: float = 3.0
const HUM_SHUT_DB: float = -9.0
const HUM_NEAR: float = 2.2
const HUM_REACH: float = 14.0

## Every peer: what stands in it, by name, and for how many players it is filled.
var items: Dictionary[String, WorldItem] = {}
var filled_for: int = 0
var is_powered: bool = true

var _body: Node3D
var _dusk: FarmDusk
var _door: Openables.Part
var _lamps: Array[Light3D] = []
var _hum: AudioStreamPlayer3D
var _look_in: float = 0.0


## On every peer, in the level's _ready(), after the furniture and the supplies.
static func create(level: Node3D, farm: Node3D, furniture: Openables, supplies: FarmSupplies, dusk: FarmDusk) -> FridgeStore:
	var store: FridgeStore = FridgeStore.new()
	store.name = NODE_NAME
	store._body = farm.find_child(BODY, true, false) as Node3D
	store._dusk = dusk
	store._door = furniture.parts_of(FURNITURE)[0]
	level.add_child(store)
	store.global_transform = store._body.global_transform
	store._lay_all(furniture)
	store.items[SODA] = supplies.items[SODA]
	return store


func _ready() -> void:
	add_to_group(&"stateful")
	multiplayer.peer_connected.connect(func(peer: int) -> void:
		if multiplayer.is_server():
			_apply_filled.rpc_id(peer, filled_for))
	_light_up()
	_hum = AudioStreamPlayer3D.new()
	_hum.name = "Hum"
	var loop: AudioStreamOggVorbis = load(HUM) as AudioStreamOggVorbis
	loop.loop = true
	_hum.stream = loop
	_hum.bus = AudioMix.HUM
	_hum.unit_size = HUM_NEAR
	_hum.max_distance = HUM_REACH
	_hum.position = Vector3(0.35, 0.3, -0.5)
	_hum.autoplay = true
	add_child(_hum)


func _lay_all(furniture: Openables) -> void:
	for share: Dictionary in SHARES:
		for called: String in share:
			var mark: Marker3D = Marker3D.new()
			mark.name = MARK % called.to_snake_case()
			mark.position = (share[called] as Array)[1] as Vector3
			_body.add_child(mark)
			var item: WorldItem = StartKit.WORLD_ITEM.instantiate() as WorldItem
			item.name = called
			item.data = ItemCatalog.data((share[called] as Array)[0] as StringName)
			items[called] = item
			add_child(item)
			furniture.stow(item, String(mark.name))
			# The first share is there from the start; the host lets the others out when there is somebody for them.
			item.set_dormant(share != SHARES[0])
	filled_for = 1


func _light_up() -> void:
	var lamp: SpotLight3D = _spot("Lamp", LAMP_AT, LAMP_TO, Vector3(LAMP_RANGE, LAMP_ANGLE, LAMP_ENERGY))
	var beam: SpotLight3D = _spot("Beam", BEAM_AT, BEAM_TO, Vector3(BEAM_RANGE, BEAM_ANGLE, BEAM_ENERGY))
	for light: SpotLight3D in [lamp, beam] as Array[SpotLight3D]:
		light.light_color = COLD
		light.distance_fade_enabled = true
		light.distance_fade_begin = FADES_FROM
		light.distance_fade_length = 4.0
		add_child(light)
		_lamps.append(light)


## `reach`: how far, how wide (degrees), how bright.
static func _spot(called: String, at: Vector3, to: Vector3, reach: Vector3) -> SpotLight3D:
	var made: SpotLight3D = SpotLight3D.new()
	made.name = called
	made.transform = Transform3D(Basis.looking_at(to - at), at)
	made.spot_range = reach.x
	made.spot_angle = reach.y
	made.light_energy = reach.z
	return made


func _process(_delta: float) -> void:
	var is_open: bool = _door.share > LIT_FROM
	for light: Light3D in _lamps:
		light.visible = is_powered and is_open
	if _hum.playing:
		_hum.volume_db = HUM_DB if is_open else HUM_SHUT_DB


func _physics_process(delta: float) -> void:
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = LOOK_EVERY
	_follow_the_wire()
	if multiplayer.is_server():
		_fill(Graybox.players(get_tree()))


func _follow_the_wire() -> void:
	var is_on: bool = not _dusk.is_out(WIRE)
	if is_on == is_powered:
		return
	is_powered = is_on
	_hum.stream = load(HUM if is_on else STOPS) as AudioStream
	_hum.play()


## Host: one more share for each of them, laid in while nobody is about; what was there once stays when somebody leaves.
func _fill(team: Array[Player]) -> void:
	var wanted: int = clampi(team.size(), 1, SHARES.size())
	if wanted > filled_for and not team.any(func(player: Player) -> bool: return player.global_position.distance_to(global_position) < UNSEEN_FROM):
		_apply_filled.rpc(wanted)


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
