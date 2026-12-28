class_name PocketLighter
extends Node3D
## The silver lighter everybody has from the first minute (the script of 2026-12-25 v23). It burns 150 seconds in all: the
## gas goes down, the flame with it, on the last of it it takes several strikes to catch, wind and running bend it. Empty,
## the hero throws it away for good. The key `lighter` takes it out and lights it, and puts it away.
##
## For other scenes (the tyre repair), on any peer:
##   PocketLighter.of(player).has_gas()          whether this player still has a lighter that burns
##   PocketLighter.who_has_gas(players)          the players of this list who do
## and on the host only:
##   PocketLighter.of(player).spend(seconds)     uses up that much of its light; call it every tick of a hold with delta
##
## The owner's peer decides whether a strike catches and how much gas is left (as with the flashlight); all others are told.
## The light itself is `PocketLight` with Kind.LIGHTER; what is seen on the model is `LighterLook`.

const NODE_NAME: String = "PocketLighter"
const ACTION: StringName = &"lighter"
## Seconds of light in a full one.
const BURN_SECONDS: float = 150.0
const ENERGY: float = 1.7
const REACH: float = 7.5
## The flame is not let to fall under this share of its size while there is gas.
const LOWEST_FLAME: float = 0.34
## Below this share of gas the flame blinks and sinks.
const WEAK_FROM: float = 0.35
## The lid takes this long before the first strike; the next one follows after STRIKE_EVERY.
const OPEN_SECONDS: float = 0.3
const STRIKE_EVERY: float = 0.6
## Out of gas: seconds from the flame's death to the throw, with two dry strikes between.
const DRY_STRIKES_AT: Array[float] = [1.1, 1.55]
const THROW_AFTER: float = 2.0
## Under the open sky the air moves this much (0 none, 1 a storm); under a roof not at all.
const OPEN_WIND: float = 0.35
const ROOF_HEIGHT: float = 8.0
const LOOK_UP_EVERY: float = 0.8
## Running bends and lowers the flame between these speeds.
const RUN_FROM: float = 2.5
const RUN_FULL: float = 7.5
const SYNC_EVERY: float = 1.0
const SYNC_STEP: float = 0.004
## The host sends what others used up in pieces of at least this many seconds.
const SPEND_STEP: float = 0.4
const MOST_AT_ONCE: float = 30.0
const MSG_EMPTY: String = "MSG_LIGHTER_EMPTY"
const MSG_NONE: String = "MSG_NO_LIGHTER"

## Every peer: 1.0 is a full one. The owner's is the true one.
var gas: float = 1.0
## Every peer: a flame is on it.
var is_burning: bool = false
## Every peer: thrown away.
var is_gone: bool = false
var player: Player

var _look: LighterLook
var _model: Node3D
var _hiss: AudioStreamPlayer3D
var _power: float = 0.0
var _lean: float = 0.0
var _wind: float = 0.0
## A draught from somewhere (the world, 0 to 1 long): the flame leans with it.
var _draught: Vector3 = Vector3.ZERO
var _time: float = 0.0
var _last_place: Vector3 = Vector3.ZERO
var _speed: Vector3 = Vector3.ZERO
var _look_up_clock: float = 0.0
var _strike_clock: float = 0.0
## Seconds since the gas ran out while it burned, -1 when that is not happening.
var _dying: float = -1.0
var _dry_strikes: int = 0
var _sync_clock: float = 0.0
var _synced: float = 1.0
var _owed: float = 0.0


static func create(of_player: Player, head: Node3D) -> PocketLighter:
	var lighter: PocketLighter = PocketLighter.new()
	lighter.name = NODE_NAME
	lighter.player = of_player
	lighter.position = PocketLight.PLACE
	lighter.set_multiplayer_authority(of_player.get_multiplayer_authority())
	head.add_child(lighter)
	return lighter


static func of(of_player: Player) -> PocketLighter:
	return of_player.lighter if of_player != null else null


## The players of `team` who can still make fire.
static func who_has_gas(team: Array[Player]) -> Array[Player]:
	return team.filter(func(one: Player) -> bool: return one.lighter.has_gas())


## The chance that one strike catches: certain on a full one, one in five on the last of it or in the wind.
static func catch_chance(gas_left: float, wind: float) -> float:
	return clampf(0.35 + gas_left * 1.6 - wind * 0.4, 0.2, 1.0)


## The share of the full flame that gas, running (0..1) and wind (0..1) leave.
static func flame_size(gas_left: float, running: float, wind: float) -> float:
	var full: float = lerpf(LOWEST_FLAME, 1.0, pow(clampf(gas_left * 1.25, 0.0, 1.0), 0.7))
	return full * (1.0 - 0.5 * running) * (1.0 - 0.35 * wind)


func _ready() -> void:
	multiplayer.peer_connected.connect(_tell_newcomer)
	_last_place = global_position


func has_gas() -> bool:
	return not is_gone and gas > 0.0


## Host: something else burns with it (the edge of the tape is melted on). Empty, it is thrown away like any other.
func spend(seconds: float) -> void:
	if not multiplayer.is_server() or not has_gas() or not is_finite(seconds):
		return
	_owed += maxf(seconds, 0.0)
	if _owed >= SPEND_STEP or _owed >= gas * BURN_SECONDS:
		_apply_spend.rpc_id(get_multiplayer_authority(), _owed)
		_owed = 0.0


## The host tells the owner's lighter what was used.
@rpc("any_peer", "call_local", "reliable")
func _apply_spend(seconds: float) -> void:
	var from: int = multiplayer.get_remote_sender_id()
	if (from != 0 and from != 1) or not is_finite(seconds):
		return
	_burn(clampf(seconds, 0.0, MOST_AT_ONCE))


## Host (a checkpoint, the next level): the lighter has this much gas again, whatever happened to it since.
func restore(value: float) -> void:
	if is_finite(value):
		_apply_state.rpc(clampf(value, 0.0, 1.0), false)


func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority() or player.is_dead or not event.is_action_pressed(ACTION) or event.is_echo():
		return
	# At a wheel and in the saddle the same key is the headlights.
	if (is_instance_valid(player.vehicle) and player.seat == 0) or player.keys_are_taken():
		return
	press()


## Owner: the key.
func press() -> void:
	if not has_gas():
		if _dying < 0.0:
			player.show_message(MSG_NONE)
		return
	player.pocket_light.toggle(PocketLight.Kind.LIGHTER)


## Every peer, from PocketLight: it came out of the pocket or went back.
func on_drawn(out: bool) -> void:
	_strike_clock = OPEN_SECONDS + CharacterAnimator.TORCH_SECONDS
	if out:
		ItemSounds.play(self, "lighter_open", -8.0, 9.0)
	elif _dying < 0.0:
		_put_out()
		ItemSounds.play(self, "lighter_close", -7.0, 10.0)


func _is_out() -> bool:
	return player.pocket_light != null and player.pocket_light.kind == PocketLight.Kind.LIGHTER


func _process(delta: float) -> void:
	_time += delta
	_publish(delta)
	var is_out: bool = _is_out()
	if not is_out and _power <= 0.0 and _dying < 0.0:
		_last_place = global_position
		return
	_feel_the_air(delta)
	if is_multiplayer_authority():
		if is_burning:
			_burn(delta)
		elif is_out and has_gas():
			_try_to_light(delta)
	if _dying >= 0.0:
		_die(delta)
	_show(delta, is_out)


## Owner: strike after strike until it catches.
func _try_to_light(delta: float) -> void:
	_strike_clock -= delta
	if _strike_clock > 0.0:
		return
	_strike_clock = STRIKE_EVERY
	_apply_strike.rpc(randf() < catch_chance(gas, _wind))


@rpc("authority", "call_local", "reliable")
func _apply_strike(catches: bool) -> void:
	ItemSounds.play(self, "lighter_strike", -8.0, 10.0)
	if _look != null and is_instance_valid(_look):
		_look.strike()
	if not catches or not _is_out():
		return
	is_burning = true
	player.pocket_light.visible = true
	ItemSounds.play(self, "lighter_whoosh", -12.0, 8.0)
	if _hiss == null:
		_hiss = ItemSounds.make_loop(self, "lighter_burn", -18.0, 5.0)
	if _hiss != null:
		_hiss.play()


## Owner: seconds of light are gone; the last one is the end of it.
func _burn(seconds: float) -> void:
	if not has_gas():
		return
	gas = maxf(gas - seconds / BURN_SECONDS, 0.0)
	if is_zero_approx(gas):
		player.show_message(MSG_EMPTY)
		_apply_empty.rpc()


## Every peer: the flame falls, two dry strikes, and it flies aside.
@rpc("authority", "call_local", "reliable")
func _apply_empty() -> void:
	gas = 0.0
	_synced = 0.0
	is_gone = true
	_dry_strikes = 0
	_dying = 0.0 if _is_out() else THROW_AFTER
	_put_out()


func _die(delta: float) -> void:
	_dying += delta
	if _dry_strikes < DRY_STRIKES_AT.size() and _dying >= DRY_STRIKES_AT[_dry_strikes] and _dying < THROW_AFTER:
		_dry_strikes += 1
		ItemSounds.play(self, "lighter_strike", -8.0, 10.0)
		if _look != null and is_instance_valid(_look):
			_look.strike()
	if _dying < THROW_AFTER:
		return
	_dying = -1.0
	_throw_away()
	if is_multiplayer_authority() and _is_out():
		player.pocket_light.shine(PocketLight.Kind.NONE)


func _throw_away() -> void:
	var world: Node = ThrownAway.world_of(player)
	if world == null:
		return
	var from: Transform3D = _model.global_transform if is_instance_valid(_model) and _model.visible else global_transform
	var view: Transform3D = player.view_transform()
	ThrownAway.toss(world, ItemCatalog.data(ItemCatalog.LIGHTER).model, from, view.basis.x - view.basis.z * 0.6, "lighter_drop")
	player.animator.let_go_of_light(ItemCatalog.LIGHTER)


func _put_out() -> void:
	if not is_burning:
		return
	is_burning = false
	if _hiss != null:
		_hiss.stop()
	if _look != null and is_instance_valid(_look):
		_look.smoke()


## How fast the hand moves, and whether there is a roof over it.
func _feel_the_air(delta: float) -> void:
	_speed = (global_position - _last_place) / maxf(delta, 0.001)
	_last_place = global_position
	_look_up_clock -= delta
	if _look_up_clock > 0.0:
		return
	_look_up_clock = LOOK_UP_EVERY
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.UP * ROOF_HEIGHT, 1)
	_wind = OPEN_WIND if get_world_3d().direct_space_state.intersect_ray(ray).is_empty() else 0.0


func _show(delta: float, is_out: bool) -> void:
	_find_the_model(is_out)
	_power = move_toward(_power, 1.0 if is_burning else 0.0, delta * (5.0 if is_burning else 8.0))
	var aside: float = -_speed.dot(player.view_transform().basis.x) * 0.22 + (0.5 + 0.5 * sin(_time * 1.7)) * _wind * 0.6
	aside += _draught.dot(player.view_transform().basis.x) * 1.4
	_lean = lerpf(_lean, clampf(aside, -0.9, 0.9), minf(1.0, delta * (7.0 + 12.0 * _draught.length())))
	var running: float = clampf((Vector2(_speed.x, _speed.z).length() - RUN_FROM) / (RUN_FULL - RUN_FROM), 0.0, 1.0)
	var size: float = flame_size(gas, running, _wind)
	size *= 1.0 - 0.45 * _draught.length()
	size *= 1.0 - smoothstep(WEAK_FROM, 0.0, gas) * 0.35 * maxf(0.0, sin(_time * 9.0) * sin(_time * 3.7))
	var power: float = _power * size
	if _look != null and is_instance_valid(_look):
		_look.show_flame(power, _lean, is_out, delta)
	if not is_out:
		return
	var light: PocketLight = player.pocket_light
	light.visible = power > 0.01
	light.light_energy = ENERGY * power * (0.92 + 0.08 * sin(_time * 23.0) + 0.06 * sin(_time * 41.0))
	light.omni_range = REACH * lerpf(0.55, 1.0, size)


## The body makes a new model each time another light comes into the hand.
func _find_the_model(is_out: bool) -> void:
	var model: Node3D = player.animator.light_model(ItemCatalog.LIGHTER) if is_out else null
	if model == null or model == _model:
		return
	_model = model
	_look = LighterLook.dress(model, player.animator.light_layers())


## Every peer: a draught of air bends the flame, whatever the wind does (the world, 0 to 1 long).
func draught(way: Vector3) -> void:
	_draught = way


## The owner's gas goes to the host (which saves it at a checkpoint) and the others.
func _publish(delta: float) -> void:
	if not is_multiplayer_authority():
		return
	_sync_clock -= delta
	if _sync_clock > 0.0 or absf(gas - _synced) < SYNC_STEP:
		return
	_sync_clock = SYNC_EVERY
	_synced = gas
	_net_gas.rpc(gas)


@rpc("authority", "call_remote", "unreliable_ordered")
func _net_gas(value: float) -> void:
	if is_finite(value) and not is_gone:
		gas = clampf(value, 0.0, 1.0)


## Owner: somebody came into the running game (PocketLight tells them whether it is out).
func _tell_newcomer(peer_id: int) -> void:
	if not is_multiplayer_authority():
		return
	await get_tree().create_timer(Flashlight.NEWCOMER_SECONDS).timeout
	if is_inside_tree() and multiplayer.get_peers().has(peer_id):
		_apply_state.rpc_id(peer_id, gas, is_burning)


@rpc("any_peer", "call_local", "reliable")
func _apply_state(value: float, burning: bool) -> void:
	var from: int = multiplayer.get_remote_sender_id()
	if (from != 0 and from != 1 and from != get_multiplayer_authority()) or not is_finite(value):
		return
	gas = clampf(value, 0.0, 1.0)
	_synced = gas
	is_gone = is_zero_approx(gas)
	_dying = -1.0
	_owed = 0.0
	is_burning = burning and _is_out() and not is_gone
	if is_multiplayer_authority() and is_gone and _is_out():
		player.pocket_light.shine(PocketLight.Kind.NONE)
