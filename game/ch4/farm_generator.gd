class_name FarmGenerator
extends Generator
## P10 on the farm (docs/chapters/ch4_mechanics.md section 2.4). The base Generator takes the fuel;
## this adds the spark plug, the choke that must be held by a friend or wedged with the wrench, and
## three cord pulls (the third starts the engine). Pulls without the choke only cough, and reset.

const PULLS_TO_START: int = 3
const PULL_RADIUS: float = 12.0
## A hold that never finishes: only "somebody is holding the choke" matters.
const ENDLESS_HOLD: float = 100000.0

## The order of the puzzle (GDD section 8, part 4C): fuel, then the spark plug, then the choke, then three pulls.
enum Phase { EMPTY, FUELED, PLUGGED, CHOKED, RUNNING }

## Hints start only once the generator step is open (the story is past the house).
var hints_open: bool = false

@export var plug_item: ItemData
@export var wrench_item: ItemData

## For the hint ladder (a puzzle in the group "puzzles").
var puzzle_id: StringName = &"farm_generator"
var hint_keys: PackedStringArray = PackedStringArray(["C4_HINT_GEN_1", "C4_HINT_GEN_2", "C4_HINT_GEN_3"])
var is_solved: bool:
	get:
		return stage == Stage.RUNNING or not hints_open

var plug_installed: bool = false
var wedged: bool = false
var pulls: int = 0

var _wedge: Interactable
var _plug_socket: Interactable


func _ready() -> void:
	super._ready()
	add_to_group(&"puzzles")
	_choke.kind = Interactable.Kind.HOLD
	_choke.hold_seconds = ENDLESS_HOLD
	_wedge = _make_part("Wedge", Vector3(0.45, 0.45, 0.3), "", Interactable.Kind.TAP)
	_plug_socket = _make_part("PlugSocket", Vector3(0.0, 0.9, 0.35), "", Interactable.Kind.TAP)
	_wedge.interacted.connect(_on_wedge)
	_plug_socket.interacted.connect(_on_plug)
	_update_prompts()


## Where the player team stands in the P10 sequence.
func phase() -> Phase:
	if stage == Stage.RUNNING:
		return Phase.RUNNING
	if stage == Stage.EMPTY:
		return Phase.EMPTY
	if not plug_installed:
		return Phase.FUELED
	return Phase.CHOKED if is_choke_set() else Phase.PLUGGED


## The choke counts as set while it is wedged or somebody holds E on it.
func is_choke_set() -> bool:
	return wedged or is_choke_held()


func is_choke_held() -> bool:
	return not (_choke.get(&"_holders") as Dictionary).is_empty()


## Host only: the cord was pulled once.
func _on_cord(player: Player) -> void:
	if not multiplayer.is_server() or stage == Stage.RUNNING:
		return
	var peer: int = player.get_multiplayer_authority()
	if stage == Stage.EMPTY:
		player.show_message("MSG_GEN_NEEDS_FUEL")
		return
	if not plug_installed:
		player.show_message("C4_MSG_GEN_NO_PLUG")
		NoiseSystem.report(global_position, PULL_RADIUS, NoiseSystem.Kind.ENGINE, peer)
		_apply_pulls.rpc(0)
		return
	if not is_choke_set():
		_apply_pulls.rpc(0)
		_cough(player)
		return
	if pulls + 1 >= PULLS_TO_START:
		_apply_pulls.rpc(0)
		_start(player)
		return
	_apply_pulls.rpc(pulls + 1)
	player.show_message("C4_MSG_GEN_SPUTTERS")
	NoiseSystem.report(global_position, PULL_RADIUS, NoiseSystem.Kind.ENGINE, peer)
	_apply_cough.rpc()


func _on_wedge(player: Player) -> void:
	if not multiplayer.is_server() or wedged or stage == Stage.RUNNING:
		return
	if stage == Stage.EMPTY:
		player.show_message("MSG_GEN_NEEDS_FUEL")
		return
	if not plug_installed:
		player.show_message("C4_MSG_GEN_NO_PLUG")
		return
	var wrench: WorldItem = player.inventory.find_item(wrench_item)
	if wrench == null:
		player.show_message("C4_MSG_NEED_WRENCH")
		return
	wrench._apply_consumed.rpc()
	_apply_wedged.rpc(true)


func _on_plug(player: Player) -> void:
	if not multiplayer.is_server() or plug_installed:
		return
	if stage == Stage.EMPTY:
		player.show_message("MSG_GEN_NEEDS_FUEL")
		return
	var plug: WorldItem = player.inventory.find_item(plug_item)
	if plug == null:
		player.show_message("C4_MSG_NEED_PLUG")
		return
	plug._apply_consumed.rpc()
	_apply_plug.rpc(true)


@rpc("authority", "call_local", "reliable")
func _apply_pulls(count: int) -> void:
	pulls = count


@rpc("authority", "call_local", "reliable")
func _apply_wedged(value: bool) -> void:
	wedged = value
	_update_prompts()


@rpc("authority", "call_local", "reliable")
func _apply_plug(value: bool) -> void:
	plug_installed = value
	_update_prompts()


func get_state() -> Dictionary:
	var state: Dictionary = super.get_state()
	state["plug"] = plug_installed
	state["wedged"] = wedged
	return state


func set_state(state: Dictionary) -> void:
	super.set_state(state)
	_apply_pulls.rpc(0)
	_apply_plug.rpc(str(state.get("plug", false)) == "true")
	_apply_wedged.rpc(str(state.get("wedged", false)) == "true")


func _send_state(peer_id: int) -> void:
	super._send_state(peer_id)
	if multiplayer.is_server():
		_apply_plug.rpc_id(peer_id, plug_installed)
		_apply_wedged.rpc_id(peer_id, wedged)


func _update_prompts() -> void:
	super._update_prompts()
	if _wedge == null:
		return
	var open: bool = stage != Stage.RUNNING
	_choke.prompt_key = "C4_PROMPT_HOLD_CHOKE" if open else ""
	_wedge.prompt_key = "C4_PROMPT_WEDGE" if open and not wedged else ""
	_plug_socket.prompt_key = "C4_PROMPT_PLUG" if open and not plug_installed else ""
	_cord.prompt_key = "PROMPT_GEN_CORD" if open else ""
