class_name PocketLight
extends OmniLight3D
## The weak light everybody always has, outside the backpack: the lamp of the button phone (the script of 2026-12-25;
## there is no lighter in the game any more). It never runs out, and is much weaker and shorter than a flashlight. The
## flashlight key lights it when no flashlight works, the phone key too. The owner's peer decides, every peer shows it.
## Player builds it under the head; hidden, dead or in the farmer's hands it stays off (as Flashlight.locked_off).

## The numbers are sent and saved: 1 was the lighter.
enum Kind { NONE = 0, PHONE = 2 }

const NODE_NAME: String = "PocketLight"
const MSG_NO_SIGNAL: String = "MSG_NO_SIGNAL"
const IDS: Dictionary[Kind, StringName] = {Kind.PHONE: ItemCatalog.PHONE}
const COLOURS: Dictionary[Kind, Color] = {Kind.PHONE: Color(0.78, 0.9, 1.0)}
const ENERGIES: Dictionary[Kind, float] = {Kind.PHONE: 1.2}
const RANGES: Dictionary[Kind, float] = {Kind.PHONE: 6.0}
## Where the light stands from the eyes: ahead and to the side of what the hand holds, so the hand is lit too.
const PLACE: Vector3 = Vector3(0.12, -0.12, -0.55)

var kind: Kind = Kind.NONE
var player: Player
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
	if kind == Kind.NONE:
		return
	if is_multiplayer_authority() and player.flashlight.locked_off:
		shine(Kind.NONE)


func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority() or player.is_dead or not event.is_action_pressed(&"phone") or event.is_echo():
		return
	toggle(Kind.PHONE)
	if kind == Kind.PHONE and not finds_network(player):
		player.show_message(MSG_NO_SIGNAL)


## Whether the phone finds a network: only where the level says so (up to the broken bridge).
static func finds_network(of: Player) -> bool:
	var world: Node = of.get_parent()
	while world != null and not world.has_method(&"has_phone_signal"):
		world = world.get_parent()
	if world == null:
		for story: Node in of.get_tree().get_nodes_in_group(&"stateful"):
			if story is RiversideStory:
				return bool(story.get_parent().call(&"has_phone_signal"))
	return world != null and bool(world.call(&"has_phone_signal"))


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
	kind = Kind.PHONE if value == Kind.PHONE else Kind.NONE
	visible = kind != Kind.NONE
	if visible:
		light_color = COLOURS[kind]
		light_energy = ENERGIES[kind]
		omni_range = RANGES[kind]
	shone.emit(kind)
