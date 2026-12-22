class_name BeltKey
extends Node
## The key of the truck after the farmer has taken it back (docs/story/SCRIPT_2026-12-22.md): the ring with the cow bell
## hangs at the back of his belt and jingles with his steps, so one hears where he is. It can be pulled off only from
## behind and only while he is busy: with somebody in his hands, before one of his cages, on all fours in a hole. When
## nobody has dared for a while he leaves it in his den. The host decides; the ring itself is the level's own part.

const RING: PackedScene = preload("res://assets/farm/models/prop_pickup_key.glb")
## The ring is small: at his belt it is drawn bigger than it lies in a hand, to be seen by the light of a torch.
const RING_SCALE: float = 1.7
## From his hips (his own space, -Z forward): behind him, below the belt.
const AT_BACK: Vector3 = Vector3(0.07, -0.06, 0.13)
const ON_BACK: Vector3 = Vector3(0.1, 0.0, 0.12)
const TOUCH: Vector3 = Vector3(0.7, 0.8, 0.5)
const JINGLE_REACH: float = 24.0
const JINGLE_DB: float = -4.0
const DEN_MARK: String = "marker_key_den_alt"
const DEN_NEAR: float = 2.2
const GROANS_AFTER: float = 1.6

signal taken(player: Player)

var at: UndergroundRules.KeyAt = UndergroundRules.KeyAt.NOWHERE
## Host: he is busy, the ring can be pulled off (every peer is told).
var is_loose: bool = false

var _level: Node3D
var _farmer: FarmsteadFarmer
var _den: Vector3
var _ring: Node3D
var _touch: StaticBody3D
var _swing: float = 0.0
var _waited: float = 0.0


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
	_touch = StaticBody3D.new()
	_touch.name = "RingTouch"
	_touch.collision_mask = 0
	_touch.collision_layer = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = TOUCH
	shape.shape = box
	_touch.add_child(shape)
	var pull: Interactable = Graybox.add_interactable(_touch, "F2_PROMPT_PULL_KEY")
	pull.interacted.connect(_on_pulled)
	_farmer.add_child(_touch)
	_farmer.rig().stepped.connect(_on_step)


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
		return
	_farmer.check_cage(_den, 1.0)


func _on_pulled(player: Player) -> void:
	if not multiplayer.is_server() or at != UndergroundRules.KeyAt.BELT or not _farmer.is_busy():
		return
	if not UndergroundRules.is_behind(_farmer.global_transform, player.global_position):
		return
	player.inventory.pick_up(item())
	if item().state != WorldItem.State.HELD:
		return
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
	var his: Transform3D = _farmer.get_global_transform_interpolated()
	var place: Vector3 = his * (_farmer.rig().hips() + back_for(_farmer.rig().crawl()))
	var hang: Basis = Basis(Vector3.UP, his.basis.get_euler().y) * Basis(Vector3.RIGHT, _swing * sin(Time.get_ticks_msec() * 0.012))
	_ring.global_transform = Transform3D(hang.scaled(Vector3.ONE * RING_SCALE), place)


## On all fours his back is up and the ring lies on it.
static func back_for(crawl: float) -> Vector3:
	return AT_BACK.lerp(ON_BACK, crawl)


func _physics_process(_delta: float) -> void:
	var place: Vector3 = _farmer.rig().hips() + back_for(_farmer.rig().crawl()) if _ring.visible else Vector3.ZERO
	_touch.position = place
	_touch.collision_layer = VehicleParts.LAYER if _ring.visible and is_loose and _am_behind() else 0


func _am_behind() -> bool:
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority():
			return UndergroundRules.is_behind(_farmer.global_transform, player.global_position)
	return false


func _on_step(where: Vector3, running: float) -> void:
	if at != UndergroundRules.KeyAt.BELT:
		return
	_swing = 0.35 + 0.3 * running
	Sfx.play_at(self, "keys", where + Vector3.UP, JINGLE_DB + 4.0 * running, randf_range(0.85, 1.0), JINGLE_REACH)
