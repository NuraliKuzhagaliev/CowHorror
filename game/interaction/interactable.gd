class_name Interactable
extends Node
## Marks its parent body as usable with E (docs/TECH_ARCHITECTURE.md section 11).
## The node must be named "Interactable" and be a direct child of a physics body.
## TAP happens at once. HOLD and COOP_HOLD fill a ring while E is held; COOP_HOLD needs two players
## holding at the same time. The host measures the time, so nobody can shorten it.

signal interacted(player: Player)
## Host: a hand that keeps the button down on something that eases does this now (DoorEase.Way; 0: it lets go).
signal eased(player: Player, way: int)
signal progress_changed(value: float)
## Every peer: a hold has come to its end.
signal finished
## Host: somebody has pressed the button on it (each press of it once, however long it is held).
signal taken_up(player: Player)

enum Kind { TAP, HOLD, COOP_HOLD }

## The ring grows only while someone is within this distance of the body.
const MAX_HOLD_DISTANCE: float = 3.5
const BOX_ROUND: StringName = &"box_round"
const SEND_STEP: float = 0.05
## An interrupted ring drains this many times faster than it filled.
const DRAIN_FACTOR: float = 3.0

## Translation key of the prompt, for example PROMPT_OPEN.
@export var prompt_key: String = ""
## True for actions on the user's own body, such as climbing. Others are decided by the host.
@export var is_local: bool = false
@export var kind: Kind = Kind.TAP
@export var hold_seconds: float = 1.0
## What a hold has done stays done when the button is let go.
@export var keeps_progress: bool = false
## How the hand does it (a gesture of PlayerSync). Empty: what it is tells (Interactor.gesture_of).
@export var hand: StringName = &""
## The work is heard this far by whoever hunts (metres, 0: not at all); the ring on the screen shows it.
@export var loudness: float = 0.0

## The work is low: whoever does it goes down on their knees for as long as they hold.
@export var kneels: bool = false

## Whoever does it holds their breath, and lets it out after.
@export var is_breathless: bool = false

## It is done with what the right hand holds (a spanner on a nut), which is brought there by whoever owns the work: the
## other hand keeps out of it.
@export var is_done_with_the_thing: bool = false

## TAP only: with the button kept down it is moved slowly instead (an old door).
var eases: bool = false
## Every peer: it trembles under the hand.
var trembles: bool = false
## While `interact` runs: how long the hand has been on its way to it already (seconds).
var head_start: float = 0.0

## While it is held the keys for left and right work at it (a wheel that turns under the palm) and move nobody's feet.
@export var steers: bool = false
## It is done press by press and not by holding (the strokes of a pump): between two of them one stays down at it.
@export var by_presses: bool = false

## The player of this machine while their hand is at it, else null.
var own_hand: Player
## What the hand takes it by; null: where the eyes meet it.
var grip: DoorHandle
## What lights up when somebody looks at it; null: its body.
var shows: Node3D

## From 0 to 1; on every peer, as told by the host.
var progress: float = 0.0

var _holders: Dictionary[int, Player] = {}
var _sent: float = 0.0


func interact(player: Player) -> void:
	interacted.emit(player)


## Host only: a hand that keeps the button down on it.
func ease_by(player: Player, way: int) -> void:
	if eases:
		eased.emit(player, way)


func required_holders() -> int:
	return 2 if kind == Kind.COOP_HOLD else 1


## Host only: a player starts or stops holding E on this.
func set_holding(player: Player, is_holding: bool) -> void:
	if kind == Kind.TAP:
		return
	var peer_id: int = player.get_multiplayer_authority()
	if is_holding:
		_holders[peer_id] = player
		taken_up.emit(player)
	else:
		_holders.erase(peer_id)


## Host: who holds the button on it now.
func holders() -> Array[Player]:
	var found: Array[Player] = []
	for peer_id: int in _holders:
		if is_instance_valid(_holders[peer_id]):
			found.append(_holders[peer_id])
	return found


func _physics_process(delta: float) -> void:
	if kind == Kind.TAP or not multiplayer.is_server():
		return
	var body: Node3D = get_parent() as Node3D
	for peer_id: int in _holders.keys():
		# Whoever has left the game is gone already: not to be put into a variable.
		if not is_instance_valid(_holders[peer_id]):
			_holders.erase(peer_id)
			continue
		var holder: Player = _holders[peer_id]
		if not holder.has_free_hands() or gap_to(body, holder.global_position) > MAX_HOLD_DISTANCE:
			_holders.erase(peer_id)
	var before: float = progress
	if _holders.size() >= required_holders():
		progress = minf(progress + delta / hold_seconds, 1.0)
	elif not keeps_progress:
		progress = maxf(progress - delta * DRAIN_FACTOR / hold_seconds, 0.0)
	if progress >= 1.0:
		var first: Player = _holders.values()[0]
		_holders.clear()
		progress = 0.0
		_apply_finished.rpc()
		_sent = 0.0
		interact(first)
	elif absf(progress - _sent) >= SEND_STEP or (progress == 0.0 and before != 0.0):
		_sent = progress
		_apply_progress.rpc(progress)


## Every peer: nothing of it is done (a checkpoint, another step on the same place).
func start_over() -> void:
	progress = 0.0
	_sent = 0.0
	progress_changed.emit(0.0)


## How far a point is from a body: from the nearest side of the box round its shape (a tarp over a whole truck; a thing
## baked into the map, whose own node stands at the map's middle), or from its middle when that is nearer.
static func gap_to(body: Node3D, point: Vector3) -> float:
	var least: float = body.global_position.distance_to(point)
	for node: Node in body.get_children():
		var shape: CollisionShape3D = node as CollisionShape3D
		if shape == null or shape.shape == null:
			continue
		var box: AABB = _box_round(shape.shape)
		var inside: Vector3 = shape.global_transform.affine_inverse() * point
		least = minf(least, (shape.global_transform * inside.clamp(box.position, box.end)).distance_to(point))
	return least


## The box round a shape, in its own space; worked out once for a shape of many corners.
static func _box_round(shape: Shape3D) -> AABB:
	if shape is BoxShape3D:
		var size: Vector3 = (shape as BoxShape3D).size
		return AABB(-size / 2.0, size)
	if not shape.has_meta(BOX_ROUND):
		var corners: PackedVector3Array = PackedVector3Array()
		if shape is ConcavePolygonShape3D:
			corners = (shape as ConcavePolygonShape3D).get_faces()
		elif shape is ConvexPolygonShape3D:
			corners = (shape as ConvexPolygonShape3D).points
		var box: AABB = AABB(corners[0], Vector3.ZERO) if not corners.is_empty() else AABB()
		for corner: Vector3 in corners:
			box = box.expand(corner)
		shape.set_meta(BOX_ROUND, box)
	return shape.get_meta(BOX_ROUND) as AABB


@rpc("authority", "call_local", "unreliable_ordered")
func _apply_progress(value: float) -> void:
	progress = value
	progress_changed.emit(value)


@rpc("authority", "call_local", "reliable")
func _apply_finished() -> void:
	progress = 0.0
	progress_changed.emit(0.0)
	finished.emit()
