class_name PocketLight
extends OmniLight3D
## The weak lights everybody has outside the backpack: the lamp of the button phone, which never runs out, and the
## silver lighter, which does (PocketLighter). Both are much weaker and shorter than a flashlight. The flashlight key
## lights the phone when no flashlight works, the phone key too; the lighter has a key of its own. One light at a time.
## The owner's peer decides, every peer shows it.
## Player builds it under the head; hidden, dead or in the farmer's hands it stays off (as Flashlight.locked_off).

## The numbers are sent.
enum Kind { NONE = 0, LIGHTER = 1, PHONE = 2 }

const NODE_NAME: String = "PocketLight"
const MSG_NO_SIGNAL: String = "MSG_NO_SIGNAL"
const IDS: Dictionary[Kind, StringName] = {Kind.LIGHTER: ItemCatalog.LIGHTER, Kind.PHONE: ItemCatalog.PHONE}
const COLOURS: Dictionary[Kind, Color] = {Kind.LIGHTER: Color(1.0, 0.66, 0.32), Kind.PHONE: Color(0.78, 0.9, 1.0)}
const ENERGIES: Dictionary[Kind, float] = {Kind.LIGHTER: PocketLighter.ENERGY, Kind.PHONE: 1.2}
const RANGES: Dictionary[Kind, float] = {Kind.LIGHTER: PocketLighter.REACH, Kind.PHONE: 6.0}
## Where the light stands from the eyes: ahead and to the side of what the hand holds, so the hand is lit too.
const PLACE: Vector3 = Vector3(0.12, -0.12, -0.55)

var kind: Kind = Kind.NONE
var player: Player
## Owner: the phone is wanted and waits for the camcorder to be back at its strap.
var _after_camera: bool = false
## The walkie-talkie in it.
var radio: PhoneRadio

## Every peer: it was taken out (or put away).
signal shone(kind: Kind)

static func create(of: Player, head: Node3D) -> PocketLight:
	var light: PocketLight = PocketLight.new()
	light.name = NODE_NAME
	light.player = of
	light.position = PLACE
	light.set_multiplayer_authority(of.get_multiplayer_authority())
	light.radio = PhoneRadio.create(of, light)
	head.add_child(light)
	return light


func _ready() -> void:
	shadow_enabled = false
	visible = false
	if is_multiplayer_authority():
		PhoneScreen.create(self)
	multiplayer.peer_connected.connect(_tell_newcomer)


## Owner: the same as Flashlight does for somebody who came into the running game.
func _tell_newcomer(peer_id: int) -> void:
	if not is_multiplayer_authority():
		return
	await get_tree().create_timer(Flashlight.NEWCOMER_SECONDS).timeout
	if is_inside_tree() and kind != Kind.NONE and multiplayer.get_peers().has(peer_id):
		_apply_kind.rpc_id(peer_id, kind)


func _process(_delta: float) -> void:
	if _after_camera and not player.camera_strap.is_out():
		shine(Kind.PHONE)
	if kind == Kind.NONE:
		return
	if is_multiplayer_authority() and (player.flashlight.locked_off or player.flashlight.has_no_hand()):
		shine(Kind.NONE)


func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority() or player.is_dead or not event.is_action_pressed(&"phone") or event.is_echo():
		return
	toggle(Kind.PHONE)
	if kind == Kind.PHONE and not finds_network(player):
		player.show_message(MSG_NO_SIGNAL)


## Whether the phone finds a network: only where the level says so (up to the broken bridge).
static func finds_network(of: Player) -> bool:
	return PlaceRules.ask(of, &"has_phone_signal", false)


## Every peer: whether it gives light now (a lighter in the hand may not have caught yet).
func is_shining() -> bool:
	return kind != Kind.NONE and visible


## Owner: lights this one, or puts it out when it burns.
func toggle(wanted: Kind) -> void:
	if kind != wanted and player.flashlight.has_no_hand():
		player.show_message(Flashlight.MSG_BOTH_HANDS)
		return
	shine(Kind.NONE if kind == wanted else wanted)


## Owner: one light at a time; a pocket light puts the flashlight out.
func shine(wanted: Kind) -> void:
	var next: Kind = Kind.NONE if player.flashlight.locked_off or player.flashlight.has_no_hand() else wanted
	if next == Kind.LIGHTER and not player.lighter.has_gas():
		next = Kind.NONE
	_after_camera = false
	if next == kind:
		return
	if next == Kind.PHONE and player.camera_strap.is_out():
		# Never both in the hands: the camera is lowered first.
		player.camera_strap.lower()
		_after_camera = true
		return
	if next != Kind.NONE:
		player.flashlight.set_on(false)
	if next == Kind.PHONE or kind == Kind.PHONE:
		Sfx.play_flat(player, "switch", -12.0)
	_apply_kind.rpc(next)


@rpc("authority", "call_local", "reliable")
func _apply_kind(value: int) -> void:
	var before: Kind = kind
	kind = value as Kind if IDS.has(value) else Kind.NONE
	# The lighter lights it when a strike catches.
	visible = kind == Kind.PHONE
	if kind != Kind.NONE:
		light_color = COLOURS[kind]
		light_energy = ENERGIES[kind]
		omni_range = RANGES[kind]
	if kind != before and Kind.LIGHTER in [kind, before]:
		player.lighter.on_drawn(kind == Kind.LIGHTER)
	shone.emit(kind)
