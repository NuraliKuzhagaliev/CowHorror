class_name Flashlight
extends SpotLight3D
## The beam of the flashlight a player carries (the scripts of 2026-12-22 and 2026-12-25). A flashlight is bought or found
## (an item with Tool.TORCH and one charge of its own, WorldItem.charge); it burns for four and a half minutes. Its contact
## is bad: the beam sinks now and then until it is shaken (TorchContact; hold the reload key). Quite empty it is thrown away
## by the hero; there are no batteries on the maps. With no working flashlight the key lights the lamp of the phone
## (PocketLight), which never runs out.
##
## The key is the button on the flashlight: pressed, it clicks, and the flashlight stays in the left hand, lit or dark.
## Held, it puts the flashlight away. In the hand (`is_out`) and lit (`is_on`) are two things. Whatever takes the left
## hand for a while (the phone, something heavy, a hiding place) gives it back afterwards. A dark one lights up when the key
## comes up again: whoever hides it in the dark must not flash with it first.

## A newcomer has this body and what it carries after this long.
const NEWCOMER_SECONDS: float = 2.0
## Seconds of light from a full charge.
const BATTERY_SECONDS: float = 270.0
const MSG_DEAD: String = "MSG_TORCH_DEAD"
const MSG_BOTH_HANDS: String = "MSG_LIGHT_BOTH_HANDS"
const MSG_SHAKE: String = "MSG_TORCH_SHAKE"
const SHAKE_ACTION: StringName = &"reload"
const ACTION: StringName = &"flashlight"
## The key held this long puts it away (seconds).
const PUT_AWAY_AFTER: float = 0.35
## The beam changes no more often than this (three flashes a second at the most); the last press is kept and done then.
const CLICK_EVERY: float = 0.17
## It gives light from here on of its way up into the hand (HandSlot.amount), and points at the ground until then.
const SHINES_FROM: float = 0.5
## The beam goes with the lamp when the hand is late behind the view (a share of the hand's turn).
const BEAM_SWAY: float = 0.8
## The lamp swings in the hand this many times as far as the hand is seen to go, so that shadows leap when one runs; it
## never goes further than this from its place (metres), and what the hand does for long (it sinks at a run) is not a swing.
const SWING: float = 4.5
const SWING_MOST: float = 0.07
const SWING_SETTLES: float = 2.5
## With a wall between the eyes and the lamp it is drawn back to this share of the way to the wall.
const BEFORE_A_WALL: float = 0.6
const BACK_TO_PLACE: float = 3.0
## It hangs low and to the left of the eyes and is held so that its beam meets the look this far ahead (metres).
const MEETS_THE_LOOK: float = 8.0
## Weak, it goes brown; each time its bad contact lets it sink below half, it crackles.
const WEAK_COLOUR: Color = Color(1.0, 0.6, 0.32)
const CRACKLES_BELOW: float = 0.5
## The words about shaking come this many times, then everybody knows.
const SHAKE_HINTS: int = 3
## Told once, with the first light.
const MSG_KEYS: String = "MSG_TORCH_KEYS"
## The makes: how far the beam goes, its angle, its colour, and how much sooner than usual it sinks.
const MAKES: Dictionary[StringName, Dictionary] = {
	ItemCatalog.FLASHLIGHT: {"range": FULL_RANGE, "angle": 34.0, "colour": Color(1.0, 0.93, 0.8), "often": 1.0},
	ItemCatalog.FLASHLIGHT_YELLOW: {"range": 16.0, "angle": 40.0, "colour": Color(1.0, 0.95, 0.8), "often": 1.0},
	ItemCatalog.FLASHLIGHT_ARMY: {"range": 23.0, "angle": 25.0, "colour": Color(1.0, 0.84, 0.58), "often": 0.72},
}
## Shaking it rattles: heard this far, told to the host this often.
const RATTLE_RADIUS: float = 3.0
const RATTLE_EVERY: float = 0.13
## Dead, it stays in the hand this long before it is thrown away.
const THROW_AFTER: float = 1.6
const LENS_GLOW: float = 2.2
const LOW_CHARGE: float = 0.15
const FULL_ENERGY: float = 2.75
const LOW_ENERGY: float = 1.25
const FULL_RANGE: float = 18.0
## The light falls off slower than a bare lamp's (a mirror throws it), and the picture of the lens (TorchBeam) does its rim.
const FALLOFF: float = 0.3
const RIM: float = 1.6
const MONSTER_WARNING_DISTANCE: float = 10.0
## Weak or near a monster the beam dips: once in each of these spans (seconds), for this long, down to this share.
const DIP_SPAN: float = 0.45
const DIP_SECONDS: Vector2 = Vector2(0.07, 0.15)
const DIP_TO: Vector2 = Vector2(0.25, 0.5)
## Anything in this group makes the beam flicker when close.
const MONSTER_GROUP: StringName = &"monsters"
## The owner tells the other peers the battery level this often, when it changed (MC section 13).
const SYNC_EVERY: float = 1.0
const SYNC_STEP: float = 0.004
## The light on the owner's hands: where it stands from the beam's start (near the eyes: no finger they see is black), how bright and how far.
const SPILL_AT: Vector3 = Vector3(0.2, 0.3, -0.3)
const SPILL_ENERGY: float = 0.55
const SPILL_RANGE: float = 1.6

var is_on: bool = false
## Every peer: it is in the left hand, lit or dark (`net_torch_out` of PlayerSync tells the others).
var is_out: bool = false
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
## Owner: it should be in the hand whenever the hand is free for it, and it shone when a pocket light took its place.
var _wants_out: bool = false
var _lit_under: bool = false
## Owner: seconds since the beam last changed, what it should do when it may change again (-1 nothing, 0 off, 1 on), and
## how long the key is held down (-1 it is not).
var _since_click: float = CLICK_EVERY
var _next_click: int = -1
var _held_for: float = -1.0
## Owner: the click comes when the key is let go.
var _clicks_late: bool = false
## Another player's body: its flashlight has just left the hand, and its owner has not said so yet.
var _is_lost: bool = false
var _rattle_clock: float = 0.0
## Seconds until a dead one flies, -1 when there is none in the hand.
var _throw_clock: float = -1.0
var _dead_item: WorldItem
var _lens: StandardMaterial3D
var _lens_model: Node3D

## Where the lamp is in the hand, seen from the eyes; the slow part of the hand's way; how much of the way to it is free.
var _rest: Vector3
var _hand_place: Vector3 = Vector3.ZERO
var _free_way: float = 1.0
var _way_to_lamp: PhysicsRayQueryParameters3D
var _was_low: bool = false
## Another player's body: the beam seen from aside.
var _bar: MeshInstance3D

static var _knows_the_key: bool = false


func _ready() -> void:
	visible = false
	_rest = position
	add_to_group(RoomLight.CARRIED)
	spot_attenuation = FALLOFF
	spot_angle_attenuation = RIM
	light_projector = TorchBeam.picture(kind())
	spot_angle = MAKES[kind()]["angle"]
	_follow_quality()
	Settings.applied.connect(_follow_quality)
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


## The picture of the lens is drawn with the shadows alone: one's own torch always has them. A friend's follows the
## graphics setting and how far they are (PlayerSync).
func _follow_quality() -> void:
	shadow_enabled = Settings.own_torch_shadow() if is_multiplayer_authority() else Settings.flashlight_shadows()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(ACTION) or event.is_echo() or _player.keys_are_taken():
		return
	if is_instance_valid(_player.vehicle) and _player.vehicle.press_light_key(_player):
		return
	if _clicks_late:
		# Down again before the last press was seen to end.
		_clicks_late = false
		toggle()
	var is_here: bool = is_out and _player.pocket_light.kind == PocketLight.Kind.NONE
	_held_for = 0.0 if is_here else -1.0
	_clicks_late = is_here and not is_on and _next_click != 1
	if not _clicks_late:
		toggle()


## The make of the flashlight that shines.
func kind() -> StringName:
	var id: StringName = ItemCatalog.id_of(item.data) if is_instance_valid(item) else ItemCatalog.FLASHLIGHT
	return id if MAKES.has(id) else ItemCatalog.FLASHLIGHT


## Every peer: it is in the hand: lit, dark, or just dead.
func is_in_hand() -> bool:
	return is_out or is_on or _throw_clock >= 0.0


## Something heavy takes both hands: nobody holds a light with it (the script of 2026-12-25, scene of the battery). Nor
## does whoever drives.
func has_no_hand() -> bool:
	return _player != null and (_player.inventory.model.heavy != "" or _player.is_driving())


## The beam has sunk: the reload key shakes it, and rings no bell meanwhile.
func needs_shaking() -> bool:
	return is_on and contact.is_sinking


## Owner: the flashlight key. The flashlight in the hand clicks; else the fullest one that still works comes out and
## shines, else the lamp of the phone.
func toggle() -> void:
	if locked_off or _player.is_dead:
		return
	if (is_on and _next_click < 0) or _next_click == 1:
		click(false)
		return
	if has_no_hand():
		_player.show_message(MSG_BOTH_HANDS)
		return
	var torch: WorldItem = item if _wants_out and is_instance_valid(item) and item.charge > 0.0 else _player.inventory.best_torch()
	if torch == null:
		if _player.pocket_light.is_reading:
			_player.pocket_light.set_lamp(not _player.pocket_light.is_lamp_on)
		else:
			_player.pocket_light.toggle(PocketLight.Kind.PHONE)
		return
	use(torch)
	_wants_out = true
	_lit_under = false
	_player.pocket_light.shine(PocketLight.Kind.NONE)
	if _player.inspect != null and _player.inspect.shows(torch):
		# It is being looked over: enough of that, light is wanted.
		_player.inspect.close()
	click(true)
	if not _knows_the_key:
		_knows_the_key = true
		var key: String = ControlBindings.label_of(ACTION)
		_player.message_requested.emit(tr(MSG_KEYS) % [key, key])


## Owner: the button. Pressed again too soon, the last press is kept until the beam may change.
func click(on: bool) -> void:
	if _since_click < CLICK_EVERY:
		_next_click = 1 if on else 0
		return
	_next_click = -1
	_since_click = 0.0
	set_on(on)


## Owner: back into the pocket.
func stow() -> void:
	_next_click = -1
	_wants_out = false
	_lit_under = false
	set_on(false)
	is_out = false


## Owner: this one goes into the hand, dark (just found, or chosen in the backpack).
func hold(torch: WorldItem) -> void:
	if torch.charge <= 0.0 or has_no_hand():
		return
	if torch != item:
		set_on(false)
	use(torch)
	_wants_out = true
	_player.pocket_light.shine(PocketLight.Kind.NONE)
	_mind_the_hand()


## Owner: a pocket light takes the hand (PocketLight), and gives it back.
func make_room() -> void:
	_lit_under = _lit_under or is_on
	_next_click = -1
	set_on(false)


func come_back() -> void:
	var was_lit: bool = _lit_under
	_lit_under = false
	if _wants_out and was_lit and not has_no_hand():
		set_on(true)


## Owner: it is in the hand while that is wanted and possible. A hiding place, a heavy thing or a fall takes it out of the
## hand; it comes back dark.
func _mind_the_hand() -> void:
	var may: bool = _wants_out and not locked_off and not has_no_hand() and not _player.is_dead
	if is_out and not may and is_on:
		set_on(false)
	is_out = may


## Another player's body: what its owner says of the flashlight. Its light changes no more often than theirs may.
func follow(out: bool, on: bool) -> void:
	_is_lost = _is_lost and (out or on)
	is_out = out and not _is_lost
	if _bar == null:
		_bar = TorchBeam.bar(self)
	var shines: bool = on and not _is_lost
	if is_on != shines and _since_click >= CLICK_EVERY:
		_since_click = 0.0
		set_on(shines)


## Every peer: it left the hand, which opens. (Whose it is learns of it a moment before or after the others.)
func _lose_it() -> void:
	_player.animator.let_go_of_light(kind())
	item = null
	_wants_out = false
	_next_click = -1
	set_on(false)
	is_out = false
	_is_lost = not is_multiplayer_authority()


## Owner: this carried flashlight is the one that shines from now on.
func use(torch: WorldItem) -> void:
	if torch != item:
		_apply_item.rpc(get_path_to(torch))
	charge = torch.charge


## Owner: somebody came into the running game; which torch shines, once this body and its things stand on their side.
func _tell_newcomer(peer_id: int) -> void:
	if not is_multiplayer_authority():
		return
	await get_tree().create_timer(NEWCOMER_SECONDS, false).timeout
	if is_inside_tree() and item != null and multiplayer.get_peers().has(peer_id):
		_apply_item.rpc_id(peer_id, get_path_to(item))
		if contact.is_sinking:
			_apply_sinking.rpc_id(peer_id, true)


@rpc("authority", "call_local", "reliable")
func _apply_item(path: NodePath) -> void:
	var torch: WorldItem = get_node_or_null(path) as WorldItem
	if torch != null and torch.data.tool == ItemData.Tool.TORCH and torch.holder_id == get_multiplayer_authority():
		item = torch
		charge = torch.charge
		_synced_charge = charge
		_is_lost = false
		_take_the_make()


func _take_the_make() -> void:
	var make: Dictionary = MAKES[kind()]
	spot_range = make["range"]
	spot_angle = make["angle"]
	light_color = make["colour"]
	light_projector = TorchBeam.picture(kind())
	contact = TorchContact.new()
	contact.plan(charge, make["often"])
	if _spill != null:
		_spill.light_color = light_color
	if _bar != null:
		_bar.material_override = MapDress.beam_material(light_color, TorchBeam.BAR_POWER)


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
	if is_multiplayer_authority() and has_no_hand():
		set_on(false)
	if item == null or (is_instance_valid(item) and _player.inventory.carries(item)):
		return
	_lose_it()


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
	if _throw_clock >= 0.0:
		return
	# The last charge packets are unreliable: nobody may find a glimmer left in it.
	_set_charge(0.0)
	_synced_charge = charge
	_dead_item = item
	_throw_clock = THROW_AFTER if is_instance_valid(item) and _player.inventory.carries(item) else -1.0
	ItemSounds.play(self, "fl_die", -8.0, 9.0)
	if multiplayer.is_server() and FlashlightSpares.current != null and not _player.is_dead:
		FlashlightSpares.current.battery_dead(_player.global_position)


## Every peer: the dead one flies aside, at once when the hand is wanted for something else. As an item it is gone (the host
## says so; nobody waits for that with a flashlight in the hand).
func _throw_away(delta: float) -> void:
	if _throw_clock < 0.0:
		return
	_throw_clock -= delta
	var is_replaced: bool = item != _dead_item or _player.pocket_light.kind != PocketLight.Kind.NONE
	if _throw_clock > 0.0 and not _player.is_dead and not is_replaced:
		return
	_throw_clock = -1.0
	if not is_instance_valid(_dead_item) or not _player.inventory.carries(_dead_item):
		return
	var make: StringName = ItemCatalog.id_of(_dead_item.data)
	var model: Node3D = _player.animator.light_model(make)
	var from: Transform3D = model.global_transform if model != null and model.visible else global_transform
	var view: Basis = _player.view_transform().basis
	var world: Node = ThrownAway.world_of(_player)
	if world != null:
		ThrownAway.toss(world, _dead_item.data.model, from, view.x * 0.7 - view.z, "can_drop")
	if item == _dead_item:
		_lose_it()
	else:
		_player.animator.let_go_of_light(make)
	_dead_item.use_up()


func _set_charge(value: float) -> void:
	charge = clampf(value, 0.0, 1.0)
	if is_instance_valid(item):
		item.charge = charge


func _process(delta: float) -> void:
	_since_click += delta
	_publish_charge(delta)
	_throw_away(delta)
	if is_multiplayer_authority():
		_mind_the_key(delta)
		_mind_the_hand()
	_follow_the_hand()
	if not visible and _lens != null:
		_lens.emission_energy_multiplier = 0.0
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
	light_color = (MAKES[kind()]["colour"] as Color) * WEAK_COLOUR.lerp(Color.WHITE, smoothstep(0.1, 0.6, energy / FULL_ENERGY))
	_crackle()
	_light_the_lens(energy / FULL_ENERGY)
	if _spill != null:
		_spill.light_energy = SPILL_ENERGY * energy / FULL_ENERGY


func _crackle() -> void:
	var is_low: bool = contact.is_sinking and contact.glow < CRACKLES_BELOW
	if is_low and not _was_low:
		ItemSounds.play(self, "fl_zap", -20.0, 6.0)
	_was_low = is_low


## Owner: the key held down puts it away; a click that came too soon is done now.
func _mind_the_key(delta: float) -> void:
	if _next_click >= 0 and _since_click >= CLICK_EVERY:
		click(_next_click == 1)
	if _held_for < 0.0:
		return
	if not Input.is_action_pressed(ACTION):
		_held_for = -1.0
		if _clicks_late:
			_clicks_late = false
			toggle()
		return
	_held_for += delta
	if _held_for >= PUT_AWAY_AFTER:
		_held_for = -1.0
		_clicks_late = false
		if is_out:
			stow()


## Every peer: it gives light when the hand has brought it up, and the beam goes with the hand.
func _follow_the_hand() -> void:
	var up: float = _player.animator.light_amount(kind()) if _player != null and _player.animator != null else 1.0
	_shine(is_on and up >= SHINES_FROM)
	if not visible:
		return
	var turn: Vector3 = HandPath.LAMP_TURN * (PI / 180.0) * (1.0 - up)
	turn += _player.animator.sway_turn() * BEAM_SWAY
	if is_shaking:
		var time: float = GameClock.msec() * 0.001
		turn += Vector3(sin(time * 27.0), sin(time * 23.0), 0.0) * 0.07
	rotation = Vector3(turn.x, turn.y, 0.0)
	if is_multiplayer_authority():
		_swing(get_process_delta_time())
		rotation += Vector3(-_rest.y, _rest.x, 0.0) / MEETS_THE_LOOK


## Owner: the lamp goes with the hand that holds it, farther than the hand is seen to go: the shadows live by it. (Others
## see it shine from the torch in this body's hand, PlayerSync.)
func _swing(delta: float) -> void:
	var hand: Vector3 = _player.animator.sway_offset()
	_hand_place = _hand_place.lerp(hand, 1.0 - exp(-SWING_SETTLES * delta))
	var swing: Vector3 = (_hand_place + (hand - _hand_place) * SWING).limit_length(SWING_MOST)
	position = (_rest + swing) * _free_way


## Owner: the lamp hangs aside of the eyes and must not shine from inside a wall.
func _physics_process(delta: float) -> void:
	if not visible or _player == null or not is_multiplayer_authority():
		return
	var eyes: Node3D = get_parent_node_3d()
	if _way_to_lamp == null:
		_way_to_lamp = PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, 1)
	_way_to_lamp.from = eyes.global_position
	_way_to_lamp.to = eyes.global_transform * (_rest * 1.25)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(_way_to_lamp)
	var free: float = 1.0 if hit.is_empty() else clampf(_way_to_lamp.from.distance_to(hit["position"]) / _rest.length() * BEFORE_A_WALL, 0.0, 1.0)
	# Out of the wall at once, back to its place gently.
	_free_way = minf(free, _free_way + BACK_TO_PLACE * delta)


## The click is heard when the light comes and goes, by everybody near.
func _shine(on: bool) -> void:
	if visible == on:
		return
	visible = on
	if not locked_off and is_inside_tree():
		ItemSounds.play(self, "fl_click", -7.0, 9.0)


## The glass of the one in the hand glows with the beam.
## The glass of a flashlight that burns.
static func glowing(glass: MeshInstance3D) -> StandardMaterial3D:
	var made: StandardMaterial3D = (glass.mesh.surface_get_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
	# The artist's glass looks backwards, into the torch.
	made.cull_mode = BaseMaterial3D.CULL_DISABLED
	made.emission_enabled = true
	return made


func _light_the_lens(share: float) -> void:
	var model: Node3D = _player.animator.light_model(kind()) if _player != null else null
	if model == null:
		return
	if model != _lens_model:
		_lens_model = model
		_lens = null
		for node: Node in model.find_children("*_lens", "MeshInstance3D", true, false):
			var glass: MeshInstance3D = node as MeshInstance3D
			_lens = glowing(glass)
			_lens.emission = light_color
			if is_multiplayer_authority():
				HeldLook.adopt(_lens)
			OwnPaint.give(glass, 0, _lens)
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
	if is_on:
		if is_multiplayer_authority():
			_wants_out = true
		is_out = true
		return
	_shine(false)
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


## Uneven dips, never more than two or three a second (a faster flicker is not safe for everybody's eyes).
func _flicker() -> float:
	var span: int = int(_flicker_time / DIP_SPAN)
	var luck: Vector3 = Vector3(hash(span) % 97, hash(span * 7 + 3) % 89, hash(span * 13 + 5) % 83) / Vector3(97.0, 89.0, 83.0)
	var long: float = lerpf(DIP_SECONDS.x, DIP_SECONDS.y, luck.x)
	var begins: float = lerpf(0.0, DIP_SPAN - long, luck.y)
	var now: float = fmod(_flicker_time, DIP_SPAN) - begins
	return lerpf(DIP_TO.x, DIP_TO.y, luck.z) if now >= 0.0 and now <= long else 1.0
