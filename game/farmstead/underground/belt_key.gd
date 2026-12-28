class_name BeltKey
extends Node
## The key of the truck after the farmer has taken it back (docs/story/SCRIPT_2026-12-22.md): the ring with the cow bell
## hangs at the back of his belt and jingles with his steps, so one hears where he is. It can be pulled off only from
## behind and only while he is busy: with somebody in his hands, before one of his cages, on all fours in a hole. It takes
## a moment, with the breath held: should he turn or be done before that, the hand comes back empty. When nobody has dared for a while he leaves it in his den. The host decides; the ring itself is the level's own part.

const RING: PackedScene = preload("res://assets/farm/models/prop_pickup_key.glb")
## The ring is small: at his belt it is drawn bigger than it lies in a hand, to be seen by the light of a torch.
const RING_SCALE: float = 1.7
## Held up before the bars of a cage it is bigger still: it has to be seen that this is the key.
const SHOWN_SCALE: float = 3.1
## From his hips (his own space, -Z forward): behind him, below the belt.
const AT_BACK: Vector3 = Vector3(0.07, -0.06, 0.13)
const ON_BACK: Vector3 = Vector3(0.1, 0.0, 0.12)
const TOUCH: Vector3 = Vector3(0.7, 0.8, 0.5)
## Out in the open his ring is heard across the whole yard; in the tunnels only so far that one can tell which way.
const JINGLE_REACH: float = 45.0
const JINGLE_REACH_BELOW: float = 24.0
## Behind him with his hands free one is told to wait, no oftener than this.
const TOLD_EVERY: float = 8.0
const JINGLE_DB: float = -4.0
const DEN_MARK: String = "marker_key_den_alt"
const DEN_NEAR: float = 2.2
const GROANS_AFTER: float = 1.6
## The ring comes away from him by so much under the hand, trembling.
const PULLED: Vector3 = Vector3(0.0, 0.05, 0.13)
const TREMBLE: float = 0.006

signal taken(player: Player)
## Host: nobody has dared for a long while: the ring lies in his den now.
signal left_in_den

var at: UndergroundRules.KeyAt = UndergroundRules.KeyAt.NOWHERE
## Host: he is busy, the ring can be pulled off (every peer is told).
var is_loose: bool = false
## Every peer: 0 at his belt, 1 in his left hand (`KeyShown`).
var in_hand: float = 0.0

var _level: Node3D
var _farmer: FarmsteadFarmer
var _den: Vector3
var _ring: Node3D
var _touch: StaticBody3D
var _swing: float = 0.0
var _waited: float = 0.0
var _pull: Interactable
var _pulled: float = 0.0
var _motion: JobMotion
var _tell_in: float = 0.0


static func create(parent: Node, level: Node3D, farmer: FarmsteadFarmer, farm: Node3D) -> BeltKey:
	var key: BeltKey = BeltKey.new()
	key.name = "BeltKey"
	key._level = level
	key._farmer = farmer
	key._den = SteppeKit.marker(farm, DEN_MARK)
	parent.add_child(key)
	key._build()
	return key


func _ready() -> void:
	multiplayer.peer_connected.connect(_send_state)


func _build() -> void:
	_ring = PsxMaterial.spawn(RING, RING_SCALE)
	_ring.name = "Ring"
	_ring.top_level = true
	_ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_farmer.add_child(_ring)
	_ring.visible = false
	ItemAura.attach(_ring)
	_touch = StaticBody3D.new()
	_touch.name = "RingTouch"
	_touch.collision_mask = 0
	_touch.collision_layer = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = TOUCH
	shape.shape = box
	_touch.add_child(shape)
	_pull = Graybox.add_interactable(_touch, "F2_PROMPT_PULL_KEY")
	_pull.kind = Interactable.Kind.HOLD
	_pull.hold_seconds = UndergroundRules.KEY_SECONDS
	_pull.shows = _ring
	_pull.is_breathless = true
	_pull.grip = DoorHandle.on(_touch, DoorHandle.Kind.RAIL, Transform3D.IDENTITY, true)
	_pull.interacted.connect(_on_pulled)
	_motion = JobMotion.add_to(_pull, func(share: float) -> void: _pulled = share, [
		JobMotion.beat(0.02, "body_cloth", -14.0), JobMotion.beat(0.3, "lib:keys", -16.0, 0.9),
		JobMotion.beat(0.72, "lib:keys", -13.0, 1.0), JobMotion.beat(0.98, "belt_snap", -8.0),
	])
	_farmer.add_child(_touch)
	_farmer.rig().stepped.connect(_on_step)


## Every peer: he shows it (`KeyShown`): it catches the light as if one looked straight at it.
func set_glint(on: bool) -> void:
	ItemAura.set_focus(_ring, on)


func item() -> WorldItem:
	return _level.parts["pickup_keys"] as WorldItem


# ---- the host -------------------------------------------------------------------------------------------------------

## Host: the ways are open and he has it (or has not any more), every fifth of a second.
func tick(delta: float, phase: int) -> void:
	if phase >= FarmsteadStory.Phase.START:
		if at != UndergroundRules.KeyAt.TAKEN:
			_set_at(UndergroundRules.KeyAt.TAKEN)
		return
	if at == UndergroundRules.KeyAt.NOWHERE:
		_waited = 0.0
		_set_at(UndergroundRules.KeyAt.BELT)
	if at == UndergroundRules.KeyAt.DEN and item().state == WorldItem.State.HELD:
		_set_at(UndergroundRules.KeyAt.TAKEN)
		for player: Player in Graybox.players(get_tree()):
			if player.get_multiplayer_authority() == item().holder_id:
				taken.emit(player)
	if at != UndergroundRules.KeyAt.BELT:
		return
	var loose: bool = _farmer.is_busy()
	if loose != is_loose:
		_apply_loose.rpc(loose)
	if phase == FarmsteadStory.Phase.KEY:
		_waited += delta
	if _waited >= UndergroundRules.LEAVES_KEY_AFTER:
		_leave_in_den()


func _leave_in_den() -> void:
	if _farmer.global_position.distance_to(_den) <= DEN_NEAR:
		_farmer.drop_errand()
		item().release(_den + Vector3.UP * 0.1, Vector3.ZERO)
		_set_at(UndergroundRules.KeyAt.DEN)
		left_in_den.emit()
		return
	_farmer.check_cage(_den, 1.0)


## Host: whether this player could have it right now.
func can_pull(player: Player) -> bool:
	return at == UndergroundRules.KeyAt.BELT and _farmer.is_busy() and _is_at_his_back(player)


func _is_at_his_back(player: Player) -> bool:
	var reach: float = UndergroundRules.KEY_REACH_CRAWLING if _on_all_fours() else UndergroundRules.KEY_REACH
	return UndergroundRules.is_behind(_farmer.global_transform, player.global_position, reach)


func _on_all_fours() -> bool:
	return _farmer.rig().crawl() > 0.5


## Host: he has turned, or is done with what kept him busy: whoever was at it lets go.
func _watch_the_hands() -> void:
	for player: Player in _pull.holders():
		var has_room: bool = player.inventory.has_room_for(item())
		if not has_room:
			player.show_message("MSG_HANDS_FULL" if player.inventory.model.heavy != "" else "MSG_BACKPACK_FULL")
		if not has_room or not can_pull(player):
			_pull.set_holding(player, false)
			(player.get_node(^"%Interactor") as Interactor).refuse()


func _on_pulled(player: Player) -> void:
	if not multiplayer.is_server() or not can_pull(player):
		return
	player.inventory.pick_up(item())
	if item().state != WorldItem.State.HELD:
		return
	_apply_snapped.rpc(player.get_multiplayer_authority())
	_set_at(UndergroundRules.KeyAt.TAKEN)
	taken.emit(player)
	# A moment later he misses the weight of it.
	get_tree().create_timer(GROANS_AFTER, false).timeout.connect(func() -> void: _farmer.investigate(_farmer.global_position))


## Host: a checkpoint was loaded. The part itself is put back by its own save.
func restore(where: UndergroundRules.KeyAt) -> void:
	_waited = 0.0
	_apply_loose.rpc(false)
	_set_at(where)


func _set_at(where: UndergroundRules.KeyAt) -> void:
	_apply_at.rpc(where)


@rpc("authority", "call_local", "reliable")
func _apply_at(where: UndergroundRules.KeyAt) -> void:
	at = where
	_ring.visible = at == UndergroundRules.KeyAt.BELT
	if at != UndergroundRules.KeyAt.BELT:
		is_loose = false


## The ring goes with the hand that has it.
@rpc("authority", "call_local", "reliable")
func _apply_snapped(peer: int) -> void:
	for player: Player in Graybox.players(get_tree()):
		if player.get_multiplayer_authority() == peer and player.animator != null:
			player.animator.take(item(), _ring.global_transform.orthonormalized(), true)


@rpc("authority", "call_local", "reliable")
func _apply_loose(loose: bool) -> void:
	is_loose = loose


func _send_state(peer: int) -> void:
	if multiplayer.is_server():
		_apply_at.rpc_id(peer, at)
		_apply_loose.rpc_id(peer, is_loose)


# ---- every peer -------------------------------------------------------------------------------------------------------

## The ring follows his hips; one can take hold of it only from where one could reach it.
func _process(delta: float) -> void:
	if not _ring.visible or not _farmer.visible:
		return
	_swing = lerpf(_swing, 0.0, 1.0 - exp(-3.0 * delta))
	if _pulled > 0.0 and not _motion.is_working():
		# Let go of, whatever had been done.
		_pulled = maxf(_pulled - delta * 4.0, 0.0)
	var his: Transform3D = _farmer.get_global_transform_interpolated()
	var place: Vector3 = his * (_farmer.rig().hips() + back_for(_farmer.rig().crawl()) + PULLED * _pulled)
	if in_hand > 0.0:
		place = place.lerp(his * _farmer.rig().hand(GiantStride.LEFT) + Vector3.DOWN * 0.08, smoothstep(0.0, 1.0, in_hand))
	if _pulled > 0.0:
		place += Vector3(sin(Time.get_ticks_msec() * 0.043), cos(Time.get_ticks_msec() * 0.037), 0.0) * TREMBLE
	var hang: Basis = Basis(Vector3.UP, his.basis.get_euler().y) * Basis(Vector3.RIGHT, _swing * sin(Time.get_ticks_msec() * 0.012))
	_ring.global_transform = Transform3D(hang.scaled(Vector3.ONE * lerpf(RING_SCALE, SHOWN_SCALE, in_hand)), place)


## On all fours his back is up and the ring lies on it.
static func back_for(crawl: float) -> Vector3:
	return AT_BACK.lerp(ON_BACK, crawl)


func _physics_process(_delta: float) -> void:
	_pull.hold_seconds = UndergroundRules.KEY_SECONDS_CRAWLING if _on_all_fours() else UndergroundRules.KEY_SECONDS
	if multiplayer.is_server():
		_watch_the_hands()
	var place: Vector3 = _farmer.rig().hips() + back_for(_farmer.rig().crawl()) if _ring.visible else Vector3.ZERO
	_touch.position = place + PULLED * _pulled if _ring.visible else place
	var is_there: bool = _ring.visible and _am_behind()
	_touch.collision_layer = VehicleParts.LAYER if is_there and is_loose else 0
	_tell_in = maxf(_tell_in - _delta, 0.0)
	if is_there and not is_loose and _tell_in <= 0.0:
		_tell_in = TOLD_EVERY
		_me().message_requested.emit("FST_MSG_NOT_BUSY")


func _am_behind() -> bool:
	var me: Player = _me()
	return me != null and not me.is_asleep and me.carrier == null and _is_at_his_back(me)


func _me() -> Player:
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority():
			return player
	return null


func _on_step(where: Vector3, running: float) -> void:
	if at != UndergroundRules.KeyAt.BELT:
		return
	_swing = 0.35 + 0.3 * running
	Sfx.play_at(self, "keys", where + Vector3.UP, JINGLE_DB + 4.0 * running, randf_range(0.85, 1.0),
		JINGLE_REACH_BELOW if where.y < UndergroundRules.BELOW else JINGLE_REACH)
