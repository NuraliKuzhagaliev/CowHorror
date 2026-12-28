class_name RepairPoint
extends StaticBody3D
## One step of a repair (jack the car, fit the wheel, tighten the nuts ...): hold E for `seconds`, with the right
## item in the hands or in the slots (docs/story/NEW_MECHANICS.md M11). Generic: the chapter listens to `completed`
## and decides what the step means; the point itself consumes nothing.
## The host measures the hold (`Interactable`). A holder who does not meet the needs, or whose step is out of order
## (`may_start`), is let go at once and told why, so no time is wasted. With `assisted`, a second player holding E on the
## same point halves the time. While somebody holds, the step makes noise (`noise_radius` every `noise_every` s), or, when
## the thing moves with the work (`moves`), at each of its beats: what is heard is also seen. A step of KEEPS_FROM seconds
## and more stays as far as it has come when the hand lets go.

## The hold finished with every need met. Host only.
signal completed(player: Player)

const MESSAGE_COOLDOWN: float = 1.5
const ASSIST_FACTOR: float = 0.5
const KEEPS_FROM: float = 1.5

@export var prompt_key: String = ""
## How long the hold takes (alone).
@export var seconds: float = 3.0
## A second player holding E on the same point at the same moment halves the time.
@export var assisted: bool = false
## The work is low: whoever does it goes down on their knees.
@export var kneels: bool = false
## The box the E ray can hit, in metres.
@export var size: Vector3 = Vector3(0.5, 0.5, 0.5)
@export var noise_radius: float = 0.0:
	set(metres):
		noise_radius = metres
		if _interactable != null:
			_interactable.loudness = metres
@export var noise_every: float = 1.5
## A sound (name in assets/audio/sfx/vehicles) played on every peer at each noise tick.
@export var step_sound: String = ""

## The item that must be in the hands, or in any slot (null = no need).
var needs_in_hands: ItemData
var needs_in_slots: ItemData
## Translation key said when a need is missing.
var needs_message: String = "VEH_MSG_NEED_ITEM"
## `func(player: Player) -> bool`: the step may start now (order of steps). It says why itself. Invalid = always.
var may_start: Callable = Callable()

## What moves while it is worked at (null: nothing).
var motion: JobMotion

var _interactable: Interactable
var _noise_clock: float = 0.0
var _told: Dictionary[int, float] = {}


func _ready() -> void:
	add_to_group(&"repair_points")
	VehItems.ensure_hook(get_tree())
	collision_layer = 1 << 2
	collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	add_child(shape)
	_interactable = Graybox.add_interactable(self, prompt_key)
	_interactable.kind = Interactable.Kind.HOLD
	_interactable.hold_seconds = seconds
	_interactable.keeps_progress = seconds >= KEEPS_FROM
	_interactable.loudness = noise_radius
	_interactable.kneels = kneels
	_interactable.interacted.connect(_on_interacted)


func interactable() -> Interactable:
	return _interactable


## Every peer, once it is in the tree: `pose(share)` moves the thing while somebody works at it, and each beat is heard.
func moves(pose: Callable, beats: Array[JobMotion.Beat]) -> JobMotion:
	if motion == null:
		motion = JobMotion.add_to(_interactable, pose, beats)
	else:
		motion.change(pose, beats)
	return motion


## Every peer: nothing of the step is done (a checkpoint).
func start_over() -> void:
	_interactable.start_over()
	if motion != null:
		motion.rest()


## Seconds one hold takes with `holders` players holding (pure).
static func seconds_for(base: float, is_assisted: bool, holders: int) -> float:
	return base * ASSIST_FACTOR if is_assisted and holders >= 2 else base


## Whether this player may hold now; says why not.
func check(player: Player) -> bool:
	if collision_layer == 0:
		# Nothing to be done here now: only a request that did not come from a hand gets this far.
		return false
	if needs_in_hands != null:
		var held: WorldItem = player.inventory.held_item()
		if held == null or held.data != needs_in_hands:
			_tell(player, needs_message)
			return false
	if needs_in_slots != null and player.inventory.find_item(needs_in_slots) == null:
		_tell(player, needs_message)
		return false
	if may_start.is_valid() and not bool(may_start.call(player)):
		return false
	return true


func _tell(player: Player, key: String) -> void:
	var peer: int = player.get_multiplayer_authority()
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - float(_told.get(peer, -100.0)) >= MESSAGE_COOLDOWN:
		_told[peer] = now
		player.show_message(key)


func _physics_process(delta: float) -> void:
	if _interactable == null or not multiplayer.is_server():
		return
	var holders: Dictionary = _interactable.get(&"_holders") as Dictionary
	for peer: int in holders.keys():
		var player: Player = holders[peer] as Player
		if is_instance_valid(player) and not check(player):
			_interactable.set_holding(player, false)
			(player.get_node(^"%Interactor") as Interactor).refuse()
	_interactable.hold_seconds = seconds_for(seconds, assisted, holders.size())
	if noise_radius > 0.0 and motion == null and _interactable.progress > 0.0 and not holders.is_empty():
		_noise_clock -= delta
		if _noise_clock <= 0.0:
			_noise_clock = noise_every
			NoiseSystem.report(global_position, noise_radius, NoiseSystem.Kind.ITEM)
			if step_sound != "":
				_apply_step_sound.rpc(step_sound)


func _on_interacted(player: Player) -> void:
	if multiplayer.is_server() and check(player):
		completed.emit(player)


## `any_peer`: a pad on a vehicle follows the driver's authority; the host's call is told apart by its sender.
@rpc("any_peer", "call_local", "reliable")
func _apply_step_sound(sound: String) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender == 0 or sender == 1:
		VehSfx.play_at(self, sound, global_position, 0.0, 1.0, maxf(noise_radius * 2.0, 12.0))
