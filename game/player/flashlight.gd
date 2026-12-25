class_name Flashlight
extends SpotLight3D
## The beam of the flashlight a player carries (the scripts of 2026-12-22 and 2026-12-25). A flashlight is bought or found
## (an item with Tool.TORCH and one charge of its own, WorldItem.charge); it burns for four and a half minutes. Its contact
## is bad: the beam sinks now and then until it is shaken (TorchContact; hold the reload key). Quite empty it is thrown away
## by the hero; there are no batteries on the maps. With no working flashlight the key lights the lamp of the phone
## (PocketLight), which never runs out.

## A newcomer has this body and what it carries after this long.
const NEWCOMER_SECONDS: float = 2.0
## Seconds of light from a full charge.
const BATTERY_SECONDS: float = 270.0
const MSG_DEAD: String = "MSG_TORCH_DEAD"
const MSG_BOTH_HANDS: String = "MSG_LIGHT_BOTH_HANDS"
const MSG_SHAKE: String = "MSG_TORCH_SHAKE"
const SHAKE_ACTION: StringName = &"reload"
## The words about shaking come this many times, then everybody knows.
const SHAKE_HINTS: int = 3
## The makes: how far the beam goes, its angle, its colour, and how much sooner than usual it sinks.
const MAKES: Dictionary[StringName, Dictionary] = {
	ItemCatalog.FLASHLIGHT: {"range": FULL_RANGE, "angle": 30.0, "colour": Color(1.0, 0.93, 0.8), "often": 1.0},
	ItemCatalog.FLASHLIGHT_YELLOW: {"range": 16.0, "angle": 36.0, "colour": Color(1.0, 0.95, 0.8), "often": 1.0},
	ItemCatalog.FLASHLIGHT_ARMY: {"range": 23.0, "angle": 22.0, "colour": Color(1.0, 0.84, 0.58), "often": 0.72},
}
## Shaking it rattles: heard this far, told to the host this often.
const RATTLE_RADIUS: float = 3.0
const RATTLE_EVERY: float = 0.13
## Dead, it stays in the hand this long before it is thrown away.
const THROW_AFTER: float = 1.6
const LENS_GLOW: float = 2.2
const LOW_CHARGE: float = 0.15
const FULL_ENERGY: float = 4.0
const LOW_ENERGY: float = 2.2
const FULL_RANGE: float = 18.0
const MONSTER_WARNING_DISTANCE: float = 10.0
const FLICKERS_PER_SECOND: float = 14.0
## Anything in this group makes the beam flicker when close.
const MONSTER_GROUP: StringName = &"monsters"
## The owner tells the other peers the battery level this often, when it changed (MC section 13).
const SYNC_EVERY: float = 1.0
const SYNC_STEP: float = 0.004
## The light on the owner's hands: where it stands from the beam's start (near the eyes: no finger they see is black), how bright and how far.
const SPILL_AT: Vector3 = Vector3(-0.2, 0.3, -0.3)
const SPILL_ENERGY: float = 0.55
const SPILL_RANGE: float = 1.6

var is_on: bool = false
## True while hiding: the light cannot be switched on.
var locked_off: bool = false
## 1.0 is a full charge: that of `item`.
var charge: float = 1.0
## Every peer: the carried flashlight that shines.
var item: WorldItem
## Every peer.
var contact: TorchContact = TorchContact.new()
var is_shaking: bool = false

var _player: Player
var _flicker_time: float = 0.0
## The little light that comes back from what the beam hits: the only light of this torch on its owner's hands.
var _spill: OmniLight3D
var _sync_clock: float = 0.0
var _synced_charge: float = 1.0
var _hints: int = 0
var _rattle_clock: float = 0.0
## Seconds until a dead one flies, -1 when there is none in the hand.
var _throw_clock: float = -1.0
var _dead_item: WorldItem
var _lens: StandardMaterial3D
var _lens_model: Node3D


func _ready() -> void:
	visible = false
	_follow_quality()
	Settings.applied.connect(_follow_quality)
	# A teammate's flashlight never runs _process(), so it needs its brightness now.
	light_energy = FULL_ENERGY
	_player = owner as Player
	if _player != null:
		(_player.get_node(^"%Inventory") as Inventory).changed.connect(_on_carried_changed)
		multiplayer.peer_connected.connect(_tell_newcomer)


## The beam starts behind the owner's own hands, where it would burn them white. It leaves out everything on `layer` (the
## viewer's own body); a weak light near the eyes (SPILL_AT) shows the hands instead.
func spare_own_body(layer: int) -> void:
	light_cull_mask &= ~layer
	shadow_caster_mask &= ~layer
	_spill = OmniLight3D.new()
	_spill.name = "Spill"
	_spill.position = SPILL_AT
	_spill.light_color = light_color
	_spill.light_energy = SPILL_ENERGY
	_spill.light_cull_mask = layer
	_spill.omni_range = SPILL_RANGE
	_spill.shadow_enabled = false
	add_child(_spill)


func _follow_quality() -> void:
	shadow_enabled = Settings.flashlight_shadows()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"flashlight"):
		toggle()


## The make of the flashlight that shines.
func kind() -> StringName:
	var id: StringName = ItemCatalog.id_of(item.data) if is_instance_valid(item) else ItemCatalog.FLASHLIGHT
	return id if MAKES.has(id) else ItemCatalog.FLASHLIGHT


## Every peer: it is in the hand, shining or just dead.
func is_in_hand() -> bool:
	return is_on or _throw_clock >= 0.0


## Something heavy takes both hands: nobody holds a light with it (the script of 2026-12-25, scene of the battery).
func has_no_hand() -> bool:
	return _player != null and _player.inventory.model.heavy != ""


## The beam has sunk: the reload key shakes it, and rings no bell meanwhile.
func needs_shaking() -> bool:
	return is_on and contact.is_sinking


## Owner: the flashlight key. The fullest flashlight that still works, else the lamp of the phone.
func toggle() -> void:
	if locked_off or _player.is_dead:
		return
	if is_on:
		set_on(false)
		Sfx.play_flat(self, "switch", -8.0)
		return
	if has_no_hand():
		_player.show_message(MSG_BOTH_HANDS)
		return
	var torch: WorldItem = _player.inventory.best_torch()
	if torch == null:
		if _player.pocket_light.is_reading:
			_player.pocket_light.set_lamp(not _player.pocket_light.is_lamp_on)
		else:
			_player.pocket_light.toggle(PocketLight.Kind.PHONE)
		return
	_player.pocket_light.shine(PocketLight.Kind.NONE)
	use(torch)
	set_on(true)
	Sfx.play_flat(self, "switch", -8.0)


## Owner: this carried flashlight is the one that shines from now on.
func use(torch: WorldItem) -> void:
	if torch != item:
		_apply_item.rpc(torch.get_path())
	charge = torch.charge


## Owner: somebody came into the running game; which torch shines, once this body and its things stand on their side.
func _tell_newcomer(peer_id: int) -> void:
	if not is_multiplayer_authority():
		return
	await get_tree().create_timer(NEWCOMER_SECONDS).timeout
	if is_inside_tree() and item != null and multiplayer.get_peers().has(peer_id):
		_apply_item.rpc_id(peer_id, item.get_path())
		if contact.is_sinking:
			_apply_sinking.rpc_id(peer_id, true)


@rpc("authority", "call_local", "reliable")
func _apply_item(path: NodePath) -> void:
	var torch: WorldItem = get_node_or_null(path) as WorldItem
	if torch != null and torch.data.tool == ItemData.Tool.TORCH and torch.holder_id == get_multiplayer_authority():
		item = torch
		charge = torch.charge
		_synced_charge = charge
		_take_the_make()


func _take_the_make() -> void:
	var make: Dictionary = MAKES[kind()]
	spot_range = make["range"]
	spot_angle = make["angle"]
	light_color = make["colour"]
	contact = TorchContact.new()
	contact.plan(charge, make["often"])
	if _spill != null:
		_spill.light_color = light_color


## Owner, while it shines: the contact goes, and comes back when it is shaken.
func _mind_the_contact(delta: float) -> void:
	if contact.wears_out(delta):
		_apply_sinking.rpc(true)
		if _hints < SHAKE_HINTS:
			_hints += 1
			_player.message_requested.emit(tr(MSG_SHAKE) % ControlBindings.label_of(SHAKE_ACTION))
	var shakes: bool = Input.is_action_pressed(SHAKE_ACTION) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not _player.input_locked
	shake(shakes, delta)


## Owner: the hand shakes it (or stops).
func shake(on: bool, delta: float) -> void:
	if on != is_shaking:
		_apply_shaking.rpc(on)
	if on and contact.is_mended(delta, charge):
		contact.plan(charge, MAKES[kind()]["often"])
		_apply_sinking.rpc(false)


@rpc("authority", "call_local", "reliable")
func _apply_shaking(on: bool) -> void:
	is_shaking = on


@rpc("authority", "call_local", "reliable")
func _apply_sinking(on: bool) -> void:
	if on:
		contact.sink()
	else:
		contact.mend()
	ItemSounds.play(self, "fl_zap", -12.0 if on else -8.0, 8.0)


## Every peer: the rattle in the hand; the host lets the monsters hear it.
func _rattle(delta: float) -> void:
	if not is_shaking:
		return
	_rattle_clock -= delta
	if _rattle_clock > 0.0:
		return
	_rattle_clock = RATTLE_EVERY
	ItemSounds.play(self, "fl_shake", -9.0, 9.0)
	if multiplayer.is_server():
		NoiseSystem.report(global_position, RATTLE_RADIUS, NoiseSystem.Kind.ITEM, get_multiplayer_authority())


## Every peer: a flashlight that left the hands takes its light with it.
func _on_carried_changed() -> void:
	if is_on and is_multiplayer_authority() and has_no_hand():
		set_on(false)
		Sfx.play_flat(self, "switch", -8.0)
	if item == null or (is_instance_valid(item) and _player.inventory.carries(item)):
		return
	item = null
	if is_multiplayer_authority():
		set_on(false)


## Owner: a battery goes into the flashlight that shines, or the emptiest one carried.
func refill(amount: float) -> void:
	if item == null:
		var torch: WorldItem = _player.inventory.emptiest_torch()
		if torch != null:
			use(torch)
	_set_charge(minf(charge + clampf(amount, 0.0, 1.0), 1.0))


## Owner: the light is gone for good: the hero throws the thing away. The host lets a spare one appear somewhere
## (FlashlightSpares).
func _burn_out() -> void:
	set_on(false)
	_player.show_message(MSG_DEAD)
	_report_dead.rpc()


@rpc("authority", "call_local", "reliable")
func _report_dead() -> void:
	# The last charge packets are unreliable: nobody may find a glimmer left in it.
	_set_charge(0.0)
	_synced_charge = charge
	_dead_item = item
	_throw_clock = THROW_AFTER if is_instance_valid(item) and _player.inventory.carries(item) else -1.0
	ItemSounds.play(self, "fl_die", -8.0, 9.0)
	if multiplayer.is_server() and FlashlightSpares.current != null and not _player.is_dead:
		FlashlightSpares.current.battery_dead(_player.global_position)


## Every peer: the dead one flies aside. As an item it is gone.
func _throw_away(delta: float) -> void:
	if _throw_clock < 0.0:
		return
	_throw_clock -= delta
	if _throw_clock > 0.0 and not _player.is_dead:
		return
	_throw_clock = -1.0
	if not is_instance_valid(_dead_item) or not _player.inventory.carries(_dead_item):
		return
	var model: Node3D = _player.animator.light_model(ItemCatalog.id_of(_dead_item.data))
	var from: Transform3D = model.global_transform if model != null and model.visible else global_transform
	var view: Basis = _player.view_transform().basis
	ThrownAway.toss(ThrownAway.world_of(_player), _dead_item.data.model, from, view.x * 0.7 - view.z, "can_drop")
	_dead_item.use_up()


func _set_charge(value: float) -> void:
	charge = clampf(value, 0.0, 1.0)
	if is_instance_valid(item):
		item.charge = charge


func _process(delta: float) -> void:
	_publish_charge(delta)
	_throw_away(delta)
	if not is_on:
		return
	contact.tick(delta, is_shaking)
	_rattle(delta)
	if is_multiplayer_authority():
		drain(delta)
		if is_zero_approx(charge):
			_burn_out()
			return
		_mind_the_contact(delta)
	_flicker_time += delta
	var energy: float = FULL_ENERGY
	if charge < LOW_CHARGE:
		energy = LOW_ENERGY
	if charge < LOW_CHARGE or is_monster_near():
		energy *= _flicker()
	energy *= contact.glow
	light_energy = energy
	_light_the_lens(energy / FULL_ENERGY)
	if _spill != null:
		_spill.light_energy = SPILL_ENERGY * energy / FULL_ENERGY


## The glass of the one in the hand glows with the beam.
func _light_the_lens(share: float) -> void:
	var model: Node3D = _player.animator.light_model(kind()) if _player != null else null
	if model == null:
		return
	if model != _lens_model:
		_lens_model = model
		_lens = null
		for node: Node in model.find_children("*_lens", "MeshInstance3D", true, false):
			var glass: MeshInstance3D = node as MeshInstance3D
			_lens = (glass.mesh.surface_get_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
			# The artist's glass looks backwards, into the torch.
			_lens.cull_mode = BaseMaterial3D.CULL_DISABLED
			_lens.emission_enabled = true
			_lens.emission = light_color
			glass.set_surface_override_material(0, _lens)
	if _lens != null:
		_lens.emission_energy_multiplier = LENS_GLOW * share


## The owner's battery level is the true one: it goes to the host (which saves it at a checkpoint) and the teammates.
func _publish_charge(delta: float) -> void:
	if not is_multiplayer_authority():
		return
	_sync_clock -= delta
	if _sync_clock > 0.0 or absf(charge - _synced_charge) < SYNC_STEP:
		return
	_sync_clock = SYNC_EVERY
	_synced_charge = charge
	_net_charge.rpc(charge)


@rpc("authority", "call_remote", "unreliable")
func _net_charge(value: float) -> void:
	if is_finite(value):
		_set_charge(value)
		_synced_charge = charge


## Host only (a checkpoint reload): puts the battery at a saved level, on the owner's peer and everywhere else.
func restore_charge(value: float) -> void:
	if not is_finite(value):
		return
	var level: float = clampf(value, 0.0, 1.0)
	_apply_charge.rpc(level)


@rpc("any_peer", "call_local", "reliable")
func _apply_charge(value: float) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if (sender != 0 and sender != 1) or not is_finite(value):
		return
	_set_charge(value)
	_synced_charge = charge


func set_on(on: bool) -> void:
	is_on = on and not locked_off and (charge > 0.0 or not is_multiplayer_authority())
	visible = is_on
	if not is_on:
		is_shaking = false


func drain(seconds: float) -> void:
	_set_charge(charge - seconds / BATTERY_SECONDS)


func is_monster_near() -> bool:
	for node: Node in get_tree().get_nodes_in_group(MONSTER_GROUP):
		var monster: Node3D = node as Node3D
		if monster == null or not _is_on_stage(monster):
			continue
		if global_position.distance_to(monster.global_position) <= MONSTER_WARNING_DISTANCE:
			return true
	return false


## A monster waiting backstage is hidden and out of play: it must not make the beam flicker.
func _is_on_stage(monster: Node3D) -> bool:
	if not monster.is_visible_in_tree():
		return false
	var cow: Zorka = monster as Zorka
	return cow == null or cow.state != Zorka.State.BACKSTAGE


## An uneven on/off pattern that changes several times a second.
func _flicker() -> float:
	var step: int = int(_flicker_time * FLICKERS_PER_SECOND)
	return 0.25 if hash(step) % 3 == 0 else 1.0
