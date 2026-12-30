class_name WorldItem
extends RigidBody3D
## An item that lies in the world, is carried, or is used up. The host decides and simulates;
## everyone else shows what the host says (docs/TECH_ARCHITECTURE.md section 8).

## Host only: it landed or smashed. NoiseSystem will use it (Stage 4, task 5).
signal made_noise(radius: float)

enum State { IN_WORLD, HELD, CONSUMED }

const GROUP: StringName = &"items"
## A lit hand flare is in this group while it burns (host only): the monsters react to it (MA-32).
const BURNING_GROUP: StringName = &"burning_flares"
## Items have their own physics layer, so players walk through them.
const LAYER: int = 1 << 2
const MASK: int = 1 | LAYER
## Landing faster than this is heard; faster than BREAK_SPEED breaks what can break.
## A bottle put down from the hands lands at about 5 m/s, a thrown one at 7 or more.
const HEARD_SPEED: float = 2.5
const BREAK_SPEED: float = 6.0
## How far an item that is only put down is heard.
const LANDING_RADIUS: float = 6.0
const SEND_EVERY_TICKS: int = 3
## On a client a flying thing is drawn between the places the host sends: this fast after them (a share a second), and at
## its place when it is this near (metres).
const FOLLOW: float = 22.0
const ARRIVED: float = 0.002
## It goes on by itself this long without a word from the host (seconds).
const GLIDES_ON: float = 0.15
## Two carriers further apart than this lose each other's end.
const CARRY_REACH: float = 2.4
## The other end is taken from this near only, so that a step does not lose it again.
const HELP_REACH: float = 2.0
const CARRY_HEIGHT: float = 0.9
const HANDS_APART: float = 0.22
## A key item that falls this far below where it began, or is carried this far away, goes home.
const KILL_DEPTH: float = 12.0
const MAX_DISTANCE_FROM_HOME: float = 700.0
## Any item, key or not, that sinks below this height is out of the world and goes home too
## (the deepest floor of the game is the riverbed at -6 m); otherwise it would fall for ever.
const VOID_Y: float = -50.0
## An item landing this close to the spot somebody hides in is their noise.
const DROP_CUE_RANGE: float = 2.5

@export var data: ItemData

var state: State = State.IN_WORLD
## The peer id of the carrier, or 0.
var holder_id: int = 0
## Who held it last (kept after a drop, for the hiding-spot cue).
var last_holder_id: int = 0
## The peer id of whoever holds the other end, or 0.
var helper_id: int = 0

## Where the item was put when the level was built: where a lost key item returns to.
var home: Vector3 = Vector3.ZERO
## A flashlight's share of its one charge (1 is full); the carrier's peer burns it down (Flashlight).
var charge: float = 1.0
## True while the item is shut away in a `SearchSpot`: invisible, out of reach, not simulated. On every peer.
var dormant: bool = false
var _dormant_snapshot: Dictionary = {}
## What hangs on a nail hangs there again when it is put back to that very place (a checkpoint, a lost key).
var _nail: Transform3D
const AT_THE_NAIL: float = 0.05
## So much round something small on a nail is as good as the thing itself for whoever looks at it (metres).
const NAIL_TOUCH: Vector3 = Vector3(0.24, 0.12, 0.2)
var _nail_touch: CollisionShape3D
## Somebody has hung or stood it exactly here (`hang_up`): it does not fall and is not moved until it is taken.
var is_hung: bool = false
var _speed_before_hit: float = 0.0
## Clients: where the host has it now and how fast it goes there, while it is on its way; and how old that word is.
var _goal: Transform3D = Transform3D.IDENTITY
var _glide: Vector3 = Vector3.ZERO
var _word_age: float = 0.0
var _is_following: bool = false
var _ticks: int = 0
var _was_moving: bool = false
var _look: Node3D
var _grip: ItemGrip


func _ready() -> void:
	# In the world: the parent may be a turned and moved map piece.
	home = global_position
	add_to_group(GROUP)
	add_to_group(&"stateful")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	collision_layer = LAYER
	collision_mask = MASK
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	freeze = not multiplayer.is_server()
	_build_look()
	body_entered.connect(_on_body_entered)
	(get_node(^"Interactable") as Interactable).interacted.connect(_on_interacted)
	multiplayer.peer_connected.connect(_send_state)
	made_noise.connect(_report_noise)


## The carrier's inventory must not keep an item that left with its level.
func _exit_tree() -> void:
	_leave_hands()


func _process(delta: float) -> void:
	if state != State.HELD:
		_follow(delta)
		return
	var carrier: Player = _holder()
	if carrier == null:
		return
	var helper: Player = _player_of(helper_id)
	if helper != null:
		_hang_between(carrier, helper)
		return
	# The hands of its carrier bring it, hold it and put it away (CharacterAnimator, HeldHands). In no hand it is not seen.
	var animator: CharacterAnimator = carrier.animator
	var is_shown: bool = animator != null and animator.shows_item(self)
	if data.is_on_strap and not is_shown:
		_hang_on_the_strap(carrier, animator)
		return
	visible = is_shown and not carrier.is_dead and carrier.camera_strap.view_amount < 1.0 and not (carrier.inspect != null and carrier.inspect.shows(self))
	if visible and carrier.is_multiplayer_authority():
		_cast_shadows(false)


## Clients: after the places the host sends, without steps.
func _follow(delta: float) -> void:
	if not _is_following:
		return
	_word_age += delta
	if _word_age < GLIDES_ON:
		_goal.origin += _glide * delta
		global_position += _glide * delta
	global_transform = global_transform.orthonormalized().interpolate_with(_goal.orthonormalized(), 1.0 - exp(-FOLLOW * delta))
	if _glide == Vector3.ZERO and global_position.distance_to(_goal.origin) < ARRIVED:
		global_transform = _goal
		_is_following = false


## Round the neck of its carrier, for everybody to see; not where the body itself is hidden.
func _hang_on_the_strap(carrier: Player, animator: CharacterAnimator) -> void:
	var place: Transform3D = animator.hip_place() if animator != null else Transform3D(Basis.IDENTITY, Vector3.INF)
	visible = place.origin.is_finite() and not carrier.is_dead and not animator.hiding
	if visible:
		global_transform = place
		if carrier.is_multiplayer_authority():
			_cast_shadows(false)


## How far up in the hand it is: 0 in the pocket, 1 held.
func draw_amount() -> float:
	var carrier: Player = _holder()
	return carrier.animator.item_amount(self) if carrier != null and carrier.animator != null else 0.0


## How a hand holds this item (ItemGrip), worked out once.
func hold_grip() -> ItemGrip:
	if _grip == null:
		_grip = ItemGrip.of_item(self)
	return _grip


## The bounds of the item's model in the item's own space.
func model_bounds() -> AABB:
	if _look == null:
		return AABB(-data.size / 2.0, data.size)
	return _look.transform * ItemGrip.bounds_of(_look)


## The carrier's own copy casts no shadow: it would be a black blob under their flashlight.
func _cast_shadows(on: bool) -> void:
	for node: Node in find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		)


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	if is_burning():
		_burn_left -= delta
		if _burn_left <= 0.0:
			extinguish()
			_apply_consumed.rpc()
			return
	if helper_id != 0:
		_check_reach()
	if state != State.IN_WORLD:
		return
	if is_lost():
		_apply_released.rpc(home, Vector3.ZERO)
		return
	_speed_before_hit = linear_velocity.length()
	_ticks += 1
	var moving: bool = not sleeping and linear_velocity.length_squared() > 0.0025
	if moving and _ticks % SEND_EVERY_TICKS == 0:
		_apply_motion.rpc(global_transform)
	elif _was_moving and not moving:
		_apply_rest.rpc(global_transform)
	_was_moving = moving


## An item that fell out of the world (any kind), or a key item that fell far below where it began
## or was carried (by a vehicle, a throw) far away. Host only. The level's own checkpoint reload
## also puts items back where the snapshot had them.
func is_lost() -> bool:
	if global_position.y < VOID_Y:
		return true
	if not (data.is_key or data.evidence_id != &"" or data.is_heavy):
		return false
	return global_position.y < home.y - KILL_DEPTH or global_position.distance_to(home) > MAX_DISTANCE_FROM_HOME


## Seconds of burning left (a lit hand flare), 0 when it is not lit.
var _burn_left: float = 0.0


func is_burning() -> bool:
	return _burn_left > 0.0


## Host only: a hand flare is lit (a throw lights it) and burns for `data.burn_seconds`.
func ignite() -> void:
	if multiplayer.is_server() and data.burn_seconds > 0.0 and state != State.CONSUMED:
		_burn_left = data.burn_seconds
		add_to_group(BURNING_GROUP)


func extinguish() -> void:
	_burn_left = 0.0
	remove_from_group(BURNING_GROUP)


## Which lit fuse counts; taking the item back or a second throw cancels the older one.
var _fuse_id: int = 0


func get_state() -> Dictionary:
	var at: Vector3 = global_position
	var saved: Dictionary = {"state": state, "pos": [at.x, at.y, at.z]}
	if data.tool == ItemData.Tool.TORCH:
		saved["charge"] = charge
	if is_hung:
		var turn: Quaternion = global_basis.get_rotation_quaternion()
		saved["hung"] = [turn.x, turn.y, turn.z, turn.w]
	return saved


## Every peer, as the level is built: it hangs here (world) until somebody takes it.
func hang(at: Transform3D) -> void:
	_nail = at
	global_transform = at
	home = at.origin
	freeze = true
	_give_nail_touch()


func _give_nail_touch() -> void:
	if _nail_touch != null:
		return
	_nail_touch = CollisionShape3D.new()
	_nail_touch.name = "NailTouch"
	var room: BoxShape3D = BoxShape3D.new()
	room.size = NAIL_TOUCH
	_nail_touch.shape = room
	add_child(_nail_touch)


## Host only: something that lies about is put exactly there (world) and stays until somebody takes it.
func hang_up(at: Transform3D) -> void:
	if multiplayer.is_server() and state == State.IN_WORLD and not dormant:
		_apply_hung.rpc(at.orthonormalized())


@rpc("authority", "call_local", "reliable")
func _apply_hung(at: Transform3D) -> void:
	_apply_released(at.origin, Vector3.ZERO, at.basis)
	is_hung = true
	freeze = true
	_is_following = false
	if not data.is_heavy:
		_give_nail_touch()
		_nail_touch.disabled = false


## Shuts the item away (a search spot that was not searched yet) or lets it out. A snapshot restored while it was
## shut away is kept and applied when it comes out (host).
func set_dormant(on: bool) -> void:
	if on == dormant:
		return
	dormant = on
	if on:
		# What burns or has a lit fuse is put out: it must not go off while it is shut away.
		_fuse_id += 1
		extinguish()
		_leave_hands()
		state = State.IN_WORLD
		holder_id = 0
		helper_id = 0
		visible = false
		freeze = true
		collision_layer = 0
		collision_mask = 0
		process_mode = Node.PROCESS_MODE_DISABLED
		return
	process_mode = Node.PROCESS_MODE_INHERIT
	visible = true
	collision_layer = LAYER
	collision_mask = MASK
	freeze = not multiplayer.is_server()
	sleeping = false
	if multiplayer.is_server() and not _dormant_snapshot.is_empty():
		var kept: Dictionary = _dormant_snapshot
		_dormant_snapshot = {}
		set_state(kept)


## Host only: a held item goes back to the world; the snapshot's inventories hand it out again.
func set_state(snapshot: Dictionary) -> void:
	if dormant:
		_dormant_snapshot = snapshot
		return
	# A fuse lit after the checkpoint must not go off in the restored world, nor a flare burn on.
	_fuse_id += 1
	extinguish()
	var saved_charge: Variant = snapshot.get("charge")
	if saved_charge is float or saved_charge is int:
		_apply_charge.rpc(float(saved_charge))
	if int(snapshot.get("state", State.IN_WORLD)) == State.CONSUMED:
		_apply_consumed.rpc()
		return
	var pos: Variant = snapshot.get("pos")
	if not pos is Array or (pos as Array).size() != 3:
		return
	var at: Vector3 = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
	var turn: Variant = _turn_from(snapshot.get("hung"))
	if turn is Quaternion:
		_apply_hung.rpc(Transform3D(Basis(turn as Quaternion), at))
		return
	_apply_released.rpc(at, Vector3.ZERO)


## The turn a hung thing was saved with, or null (it was not hung, or the save is damaged).
static func _turn_from(saved: Variant) -> Variant:
	if not saved is Array or (saved as Array).size() != 4:
		return null
	var parts: Array[float] = []
	for part: Variant in saved as Array:
		if not (part is float or part is int) or not is_finite(float(part)):
			return null
		parts.append(float(part))
	var turn: Quaternion = Quaternion(parts[0], parts[1], parts[2], parts[3])
	return turn.normalized() if turn.length() > 0.5 else null


## Host only: into somebody's hands or pockets.
func take(player: Player) -> void:
	if data.evidence_id != &"" and ChapterDirector.current != null:
		ChapterDirector.current.collect_evidence(data.evidence_id)
	_fuse_id += 1
	_apply_held.rpc(player.get_multiplayer_authority())


## Host only: gone for good, on every peer (eaten, spent).
func use_up() -> void:
	if multiplayer.is_server():
		_apply_consumed.rpc()


## Every peer: how much light a flashlight has left (from the host: a checkpoint, a new peer).
@rpc("authority", "call_local", "reliable")
func _apply_charge(value: float) -> void:
	if is_finite(value):
		charge = clampf(value, 0.0, 1.0)


## Host only: the second carrier puts their end down; the first keeps carrying.
func let_go_helper() -> void:
	_apply_helper.rpc(0)


## Host only: back into the world, moving, turned as it was in the hand and spinning (radians a second).
func release(at: Vector3, velocity: Vector3, turn: Basis = Basis.IDENTITY, spin: Vector3 = Vector3.ZERO) -> void:
	_apply_released.rpc(at, velocity, turn.orthonormalized(), spin)
	if data.ring_delay > 0.0:
		_start_alarm()


## Host only: a placed alarm clock rings after its delay, a pulse of noise every second.
## Taken back into somebody's hands, or placed again, the older ring stops.
func _start_alarm() -> void:
	_fuse_id += 1
	var id: int = _fuse_id
	get_tree().create_timer(data.ring_delay, false).timeout.connect(_ring.bind(id, data.ring_seconds))


func _ring(id: int, seconds_left: float) -> void:
	if state != State.IN_WORLD or id != _fuse_id or seconds_left <= 0.0:
		return
	NoiseSystem.report(global_position, data.ring_radius, NoiseSystem.Kind.ITEM)
	_apply_ring_sound.rpc()
	get_tree().create_timer(1.0, false).timeout.connect(_ring.bind(id, seconds_left - 1.0))


## STUB sound (see docs/SOUND_TODO.md): a metal tick until a real bell is recorded.
@rpc("authority", "call_local", "reliable")
func _apply_ring_sound() -> void:
	Sfx.play_at(self, "hit_metal", global_position, -2.0, 1.6, 30.0)


## Host only: an item that left the map lies down again at a safe spot (MapBounds).
func put_back(at: Vector3) -> void:
	if multiplayer.is_server() and state == State.IN_WORLD:
		_apply_released.rpc(at, Vector3.ZERO)


## Host only: thrown. Only a throw lights a firecracker's fuse; dropping one is safe.
func throw(at: Vector3, velocity: Vector3, turn: Basis = Basis.IDENTITY, spin: Vector3 = Vector3.ZERO) -> void:
	release(at, velocity, turn, spin)
	ignite()
	if data.fuse_seconds > 0.0:
		_fuse_id += 1
		get_tree().create_timer(data.fuse_seconds, false).timeout.connect(_burst.bind(_fuse_id))


## An item that falls where the one who dropped it is hiding gives that player away: the noise is
## attributed to them, so a monster that hears it gets a cue for the spot (docs/GDD.md 9.7).
func _report_noise(radius: float) -> void:
	var dropper: Player = _player_of(last_holder_id)
	var source: int = 0
	if dropper != null and dropper.hiding.spot != null and dropper.hiding.spot.global_position.distance_to(global_position) <= DROP_CUE_RANGE:
		source = last_holder_id
	NoiseSystem.report(global_position, radius, NoiseSystem.Kind.ITEM, source)


## Host only: the fuse is out. Taken back into somebody's hands before that, it does not go off.
func _burst(fuse_id: int) -> void:
	if state != State.IN_WORLD or fuse_id != _fuse_id:
		return
	NoiseSystem.report(global_position, data.burst_radius, NoiseSystem.Kind.ITEM)
	_apply_end_sound.rpc()
	_apply_consumed.rpc()


func _on_interacted(player: Player) -> void:
	if data.is_lore:
		if player.inspect != null:
			player.inspect.open_item(self)
		return
	if state == State.IN_WORLD:
		# Shut away in a drawer, in the stock of the shop or in the story: no hand gets there.
		if dormant or collision_layer == 0:
			return
		player.inventory.pick_up(self)
	elif _can_help(player):
		if player.global_position.distance_to(_holder().global_position) > HELP_REACH:
			player.show_message("MSG_HELP_CLOSER")
			(player.get_node(^"%Interactor") as Interactor).refuse()
			return
		_apply_helper.rpc(player.get_multiplayer_authority())


@rpc("authority", "call_local", "reliable")
func _apply_held(peer_id: int) -> void:
	_leave_hands()
	var was_lying: bool = state == State.IN_WORLD and visible and is_visible_in_tree()
	var lay: Transform3D = global_transform
	_is_following = false
	is_hung = false
	ItemSounds.play_at(self, "take_" + ItemSounds.weight_of(data), lay.origin, -9.0, 10.0)
	state = State.HELD
	holder_id = peer_id
	ItemAura.set_focus(_look, false)
	ItemAura.detach(_look)
	freeze = true
	# Something two people can carry stays visible to the E ray, for the second one.
	collision_layer = LAYER if data.two_person else 0
	collision_mask = 0
	if data.two_person:
		_set_prompt("PROMPT_HELP_CARRY")
	var carrier: Player = _holder()
	if carrier != null:
		if was_lying and carrier.animator != null:
			carrier.animator.take(self, lay)
		carrier.inventory.remember(self)


@rpc("authority", "call_local", "reliable")
func _apply_released(at: Vector3, velocity: Vector3, turn: Basis = Basis.IDENTITY, spin: Vector3 = Vector3.ZERO) -> void:
	_leave_hands()
	state = State.IN_WORLD
	is_hung = false
	if holder_id != 0:
		last_holder_id = holder_id
	holder_id = 0
	helper_id = 0
	_set_prompt("PROMPT_INSPECT" if data.is_lore else "PROMPT_PICK_UP")
	ItemAura.attach(_look)
	visible = true
	collision_layer = LAYER
	collision_mask = MASK
	var hangs: bool = _nail_touch != null and velocity.is_zero_approx() and at.distance_to(_nail.origin) < AT_THE_NAIL
	global_transform = _nail if hangs else Transform3D(turn, at)
	if _nail_touch != null:
		_nail_touch.disabled = not hangs
	_goal = global_transform
	_glide = velocity
	_word_age = 0.0
	_is_following = not multiplayer.is_server()
	freeze = hangs or not multiplayer.is_server()
	linear_velocity = velocity
	angular_velocity = spin
	sleeping = false
	_speed_before_hit = velocity.length()


@rpc("authority", "call_local", "reliable")
func _apply_consumed() -> void:
	extinguish()
	_leave_an_empty()
	_leave_hands()
	state = State.CONSUMED
	holder_id = 0
	helper_id = 0
	visible = false
	freeze = true
	collision_layer = 0
	collision_mask = 0


@rpc("authority", "call_local", "reliable")
func _apply_helper(peer_id: int) -> void:
	var old: Player = _player_of(helper_id)
	if old != null:
		old.inventory.forget(self)
	helper_id = peer_id
	var helper: Player = _player_of(peer_id)
	if helper != null:
		helper.inventory.remember(self)


@rpc("authority", "call_remote", "unreliable_ordered")
func _apply_motion(where: Transform3D) -> void:
	if state != State.IN_WORLD:
		return
	if _is_following and _word_age > 0.005:
		_glide = ((where.origin - _goal.origin) / _word_age + _glide) if _word_age < GLIDES_ON else (where.origin - _goal.origin) / _word_age
	_goal = where
	_word_age = 0.0
	_is_following = true


@rpc("authority", "call_remote", "reliable")
func _apply_rest(where: Transform3D) -> void:
	if state != State.IN_WORLD:
		return
	_goal = where
	_glide = Vector3.ZERO
	_is_following = visible and global_position.distance_to(where.origin) < 3.0
	if not _is_following:
		global_transform = where


## A bang for a firecracker that went off, a smash for something fragile; heard by everybody.
@rpc("authority", "call_local", "reliable")
func _apply_end_sound() -> void:
	if data.fuse_seconds > 0.0:
		Sfx.play_at(self, "bang", global_position, 3.0, 1.0, 60.0)
		Vfx.burst(self, global_position, Color(1.0, 0.75, 0.3), 28, 7.0, 0.09)
		Vfx.flash(self, global_position + Vector3.UP * 0.3, Color(1.0, 0.8, 0.5), 4.0, 9.0, 0.25)
	elif data.breaks:
		Sfx.play_at(self, "glass_break", global_position, 0.0, 1.0, 40.0)
		Vfx.burst(self, global_position, Color(0.75, 0.9, 0.95), 24, 3.5, 0.05, 9.0, 1.0)


@rpc("authority", "call_local", "unreliable")
func _apply_impact(loudness: float) -> void:
	Sfx.play_at(self, data.impact_sound, global_position, linear_to_db(clampf(loudness, 0.1, 1.0)) - 3.0, 1.0, 25.0)
	if loudness >= 1.0:
		Vfx.burst(self, global_position, Color(0.7, 0.65, 0.55, 0.8), 8, 1.6, 0.07, 2.0, 0.6)


func _on_body_entered(_body: Node) -> void:
	if not multiplayer.is_server() or state != State.IN_WORLD or _speed_before_hit < HEARD_SPEED:
		return
	var is_hard: bool = _speed_before_hit >= BREAK_SPEED
	_speed_before_hit = 0.0
	made_noise.emit(data.noise_radius if is_hard else LANDING_RADIUS)
	if not (is_hard and data.breaks):
		_apply_impact.rpc(1.0 if is_hard else 0.5)
	if is_hard and data.breaks:
		# Not now: the physics step that reported the hit is still running.
		_apply_end_sound.rpc.call_deferred()
		_apply_consumed.rpc.call_deferred()


## Brings a newly connected peer up to date.
func _send_state(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	if data.tool == ItemData.Tool.TORCH:
		_apply_charge.rpc_id(peer_id, charge)
	match state:
		State.IN_WORLD when is_hung:
			_apply_hung.rpc_id(peer_id, global_transform)
		State.IN_WORLD:
			_apply_rest.rpc_id(peer_id, global_transform)
		State.HELD:
			_apply_held.rpc_id(peer_id, holder_id)
			if helper_id != 0:
				_apply_helper.rpc_id(peer_id, helper_id)
		State.CONSUMED:
			_apply_consumed.rpc_id(peer_id)


func _can_help(player: Player) -> bool:
	return (
		state == State.HELD and data.two_person and helper_id == 0
		and player.get_multiplayer_authority() != holder_id and player.inventory.model.heavy == ""
	)


func _check_reach() -> void:
	var carrier: Player = _holder()
	var helper: Player = _player_of(helper_id)
	if carrier == null or helper == null:
		let_go_helper()
	elif carrier.global_position.distance_to(helper.global_position) > CARRY_REACH:
		let_go_helper()


## Level with the hands, its long side running from one carrier to the other.
func _hang_between(carrier: Player, helper: Player) -> void:
	visible = true
	var from: Vector3 = carrier.global_position
	var to: Vector3 = helper.global_position
	var along: Vector3 = Vector3(to.x - from.x, 0.0, to.z - from.z)
	var facing: Basis = Basis.looking_at(along) if along.length() > 0.1 else carrier.global_basis
	global_transform = Transform3D(facing, (from + to) / 2.0 + Vector3.UP * CARRY_HEIGHT)
	for bearer: Player in [carrier, helper] as Array[Player]:
		if bearer.animator != null:
			bearer.animator.bear(ends_for(-1.0 if bearer == carrier else 1.0))


## Where a bearer's hands are under this thing (world): the left, the right. `end` is -1 for the one its -Z points away
## from (the carrier), 1 for the helper.
func ends_for(end: float) -> Array[Vector3]:
	var aside: float = minf(data.size.x / 2.0, HANDS_APART)
	# Something round is taken where its rim is.
	var along: float = data.size.z / 2.0
	if data.size.x > HANDS_APART * 2.0:
		along = sqrt(maxf(along * along - aside * aside, 0.0))
	var under: float = -data.size.y / 2.0
	return [
		global_transform * Vector3(aside * end, under, -along * end), global_transform * Vector3(-aside * end, under, -along * end),
	]


## Every peer: an empty bottle or can is thrown aside by whoever drank it.
func _leave_an_empty() -> void:
	var drinker: Player = _holder()
	if state != State.HELD or drinker == null or data.tool != ItemData.Tool.EAT or not visible or MouthPose.way_of(data.size) != MouthPose.Way.DRINK:
		return
	var world: Node = ThrownAway.world_of(drinker)
	if world != null:
		var view: Basis = drinker.view_transform().basis
		var empty: ThrownAway = ThrownAway.toss(world, data.model, global_transform, view.x - view.z * 0.5, "can_drop")
		var drop: Liquid = ItemInside.liquid_in(empty)
		if drop != null:
			drop.level = 0.0
			drop.wanted = 0.0


func _leave_hands() -> void:
	for peer_id: int in [holder_id, helper_id]:
		var carrier: Player = _player_of(peer_id)
		if carrier != null:
			carrier.inventory.forget(self)


func _set_prompt(key: String) -> void:
	(get_node(^"Interactable") as Interactable).prompt_key = key


func _holder() -> Player:
	return _player_of(holder_id)


func _player_of(peer_id: int) -> Player:
	if peer_id == 0 or not is_inside_tree():
		return null
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		# The same session only (a test runs a host and a client side by side in one tree).
		if node.get_multiplayer_authority() == peer_id and node.multiplayer == multiplayer:
			return node as Player
	return null


func _build_look() -> void:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = data.size
	(get_node(^"Shape") as CollisionShape3D).shape = box
	_look = data.model.instantiate() as Node3D
	# The model rests on the bottom of the box.
	_look.position.y = data.model_lift()
	add_child(_look)
	ItemAura.attach(_look)
	if data.is_lore:
		# Only looked at, by whoever wants to: the host has nothing to decide.
		(get_node(^"Interactable") as Interactable).is_local = true
		_set_prompt("PROMPT_INSPECT")


## Where the model is drawn (world): a flashlight in the left hand is shown by that hand's own model. Not finite: nowhere.
func look_place() -> Transform3D:
	var carrier: Player = _holder() if state == State.HELD else null
	var light: Node3D = carrier.animator.light_model(ItemCatalog.id_of(data)) if carrier != null and data.tool == ItemData.Tool.TORCH else null
	if light != null and light.visible:
		return light.global_transform * _look.transform
	return _look.global_transform if visible else Transform3D(Basis.IDENTITY, Vector3.INF)


## A copy of the model without its rim, for looking it over (ItemInspect).
func look_copy() -> Node3D:
	var copy: Node3D = _look.duplicate() as Node3D
	ItemAura.detach(copy)
	return copy
