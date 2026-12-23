class_name PocketLight
extends OmniLight3D
## The two weak lights everybody always has, outside the backpack (the script of 2026-12-22): the silver lighter and the
## button phone's screen. They never run out and light only a step or two. The flashlight key lights the lighter when no
## flashlight works; the phone key wakes the phone. The owner's peer decides, every peer shows it.
## Player builds it under the head; hidden, dead or in the farmer's hands it stays off (as Flashlight.locked_off).

enum Kind { NONE, LIGHTER, PHONE }

const NODE_NAME: String = "PocketLight"
const MSG_NO_SIGNAL: String = "MSG_NO_SIGNAL"
const IDS: Dictionary[Kind, StringName] = {Kind.LIGHTER: ItemCatalog.LIGHTER, Kind.PHONE: ItemCatalog.PHONE}
const COLOURS: Dictionary[Kind, Color] = {Kind.LIGHTER: Color(1.0, 0.66, 0.32), Kind.PHONE: Color(0.62, 0.85, 0.72)}
const ENERGIES: Dictionary[Kind, float] = {Kind.LIGHTER: 1.3, Kind.PHONE: 0.8}
const RANGES: Dictionary[Kind, float] = {Kind.LIGHTER: 5.0, Kind.PHONE: 4.0}
## Where the light stands from the eyes: ahead and to the side of what the hand holds, so the hand is lit too.
const PLACE: Vector3 = Vector3(0.12, -0.12, -0.55)
## The flame's trembling: how much of its light and how fast.
const TREMBLE: float = 0.16
const TREMBLE_SPEED: float = 9.0

var kind: Kind = Kind.NONE
var player: Player

var _clock: float = 0.0


static func create(of: Player, head: Node3D) -> PocketLight:
	var light: PocketLight = PocketLight.new()
	light.name = NODE_NAME
	light.player = of
	light.position = PLACE
	light.set_multiplayer_authority(of.get_multiplayer_authority())
	head.add_child(light)
	return light


func _ready() -> void:
	shadow_enabled = false
	visible = false
	multiplayer.peer_connected.connect(_tell_newcomer)


## Owner: the same as Flashlight does for somebody who came into the running game.
func _tell_newcomer(peer_id: int) -> void:
	if not is_multiplayer_authority():
		return
	await get_tree().create_timer(Flashlight.NEWCOMER_SECONDS).timeout
	if is_inside_tree() and kind != Kind.NONE and multiplayer.get_peers().has(peer_id):
		_apply_kind.rpc_id(peer_id, kind)


func _process(delta: float) -> void:
	if kind == Kind.NONE:
		return
	if is_multiplayer_authority() and player.flashlight.locked_off:
		shine(Kind.NONE)
		return
	_clock += delta
	if kind == Kind.LIGHTER:
		light_energy = ENERGIES[kind] * (1.0 - TREMBLE * absf(sin(_clock * TREMBLE_SPEED) * sin(_clock * TREMBLE_SPEED * 0.37)))


func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority() or player.is_dead or not event.is_action_pressed(&"phone") or event.is_echo():
		return
	toggle(Kind.PHONE)
	if kind == Kind.PHONE and StressDirector.current != null and StressDirector.current.own_active:
		player.show_message(MSG_NO_SIGNAL)


## Owner: lights this one, or puts it out when it burns.
func toggle(wanted: Kind) -> void:
	shine(Kind.NONE if kind == wanted else wanted)


## Owner: one light at a time; a pocket light puts the flashlight out.
func shine(wanted: Kind) -> void:
	var next: Kind = Kind.NONE if player.flashlight.locked_off else wanted
	if next == kind:
		return
	if next != Kind.NONE:
		player.flashlight.set_on(false)
	Sfx.play_flat(player, "switch", -12.0)
	_apply_kind.rpc(next)


@rpc("authority", "call_local", "reliable")
func _apply_kind(value: int) -> void:
	kind = clampi(value, 0, Kind.size() - 1) as Kind
	visible = kind != Kind.NONE
	if visible:
		light_color = COLOURS[kind]
		light_energy = ENERGIES[kind]
		omni_range = RANGES[kind]
