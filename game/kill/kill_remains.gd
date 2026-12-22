class_name KillRemains
extends Node3D
## What kills leave behind in a level (docs/KILL_SCENE.md): torn arms that fly and lie where they fell, and the bodies.
## Nothing here is removed by a timer: remains stay while the level is loaded, are saved with every checkpoint
## (`stateful`) and come back exactly from a save; a remain that came after the checkpoint is gone after a reload,
## because the world is put back as the checkpoint had it.
##
## Network: every peer adds a remain itself when its own copy of the kill scene reaches that moment (same id, same
## start). The host alone simulates a flying arm; the others hold a frozen copy that follows the host's pose and snaps to
## the host's resting pose when it settles. A peer whose level is new (a reload, a late joiner) asks the host for the
## whole list.
##
## Limit: at most `MAX_LIVE` remains keep physics and a collision shape. When there are more, the oldest become inert:
## frozen where they lie, no shape, still drawn. Nothing is deleted. A body never had physics, so it only counts.

const NODE_NAME: String = "KillRemains"
const KIND_ARM: String = "arm"
const KIND_CORPSE: String = "corpse"
const MAX_LIVE: int = 40
## More entries than this in a message are not believed.
const MAX_ENTRIES: int = 400
const MAX_ID_LENGTH: int = 40
## An arm still moving after this long is stopped where it is.
const SETTLE_SECONDS: float = 6.0
## The host sends a moving arm's pose every this many physics ticks (20 per second at 60 Hz).
const SEND_EVERY_TICKS: int = 3
const ARM_MASS: float = 3.5
## The torn arm's collision capsules.
const ARM_RADIUS: float = 0.05
## Clients ease a moving arm toward the host's newest pose this fast.
const FOLLOW_RATE: float = 18.0
const ARM_SPLAT_RADIUS: float = 0.35
const BODY_POOL_RADIUS: float = 0.85
## Where the body's pool lies, in the corpse's own space (the neck and chest of a body on its back).
const BODY_POOL_AT: Vector3 = Vector3(0.0, 0.0, 1.15)

signal remains_changed

## Entries in the order they came: {"id", "kind", "ch", "side", "t" (transform as 12 floats), "settled", "inert"}.
var entries: Array[Dictionary] = []

var _nodes: Dictionary[String, Node3D] = {}
var _ages: Dictionary[String, float] = {}
var _targets: Dictionary[String, Transform3D] = {}
var _tick: int = 0
## Client: a host's settle for an arm this peer has not made yet (its own scene is behind): applied when it is made.
var _early_settles: Dictionary[String, Array] = {}


## The level's store, made on first use. The same name under the same level on every peer, so its calls arrive.
static func ensure_in(level: Node) -> KillRemains:
	var found: KillRemains = level.get_node_or_null(NODE_NAME) as KillRemains
	if found != null:
		return found
	var store: KillRemains = KillRemains.new()
	store.name = NODE_NAME
	level.add_child(store)
	return store


func _ready() -> void:
	add_to_group(&"stateful")
	var peer: MultiplayerPeer = multiplayer.multiplayer_peer
	if peer != null and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED and not multiplayer.is_server():
		# A level that is new here (a reload, a late joiner): the host has the list.
		if multiplayer.get_peers().has(1):
			_request_all.rpc_id(1)
		else:
			# Coming into a running game: the level stands before the host lets us in (JoinHandshake).
			multiplayer.peer_connected.connect(_on_let_in)


func _on_let_in(peer_id: int) -> void:
	if peer_id == 1:
		_request_all.rpc_id(1)


# ---- adding (every peer, from its own copy of the kill scene) -------------------------------------------------------

## An arm torn off: `at` is where its mesh's space is in the world, `throw` its first velocity, `spin` its turn.
func add_arm(id: String, character: int, side: int, at: Transform3D, throw: Vector3, spin: Vector3) -> void:
	if has_entry(id) or not _valid_id(id):
		return
	var entry: Dictionary = {"id": id, "kind": KIND_ARM, "ch": character, "side": side, "t": KillRemains.pack(at), "settled": false, "inert": false}
	var node: Node3D = _build(entry, true)
	if node == null:
		return
	entries.append(entry)
	if _early_settles.has(id):
		entry["t"] = _early_settles[id]
		_early_settles.erase(id)
		_settle_here(entry)
	var body: RigidBody3D = node as RigidBody3D
	if body != null and _is_host():
		body.linear_velocity = throw
		body.angular_velocity = spin
	_enforce_limit()
	remains_changed.emit()


## A body left where it died (`at` = the corpse's feet and facing).
func add_corpse(id: String, character: int, side: int, at: Transform3D) -> void:
	if has_entry(id) or not _valid_id(id):
		return
	var entry: Dictionary = {"id": id, "kind": KIND_CORPSE, "ch": character, "side": side, "t": KillRemains.pack(at), "settled": true, "inert": false}
	if _build(entry, true) == null:
		return
	entries.append(entry)
	_enforce_limit()
	remains_changed.emit()


## Takes one remain away at once (only for a peer that ran ahead of the host's rescue: the host never made it).
func discard(id: String) -> void:
	var node: Node3D = _nodes.get(id) as Node3D
	if node != null:
		remove_child(node)
		node.queue_free()
	_nodes.erase(id)
	_targets.erase(id)
	_ages.erase(id)
	for index: int in entries.size():
		if entries[index]["id"] == id:
			entries.remove_at(index)
			break
	remains_changed.emit()


func has_entry(id: String) -> bool:
	return _nodes.has(id)


func node_of(id: String) -> Node3D:
	return _nodes.get(id) as Node3D


func live_count() -> int:
	var count: int = 0
	for entry: Dictionary in entries:
		if not bool(entry["inert"]):
			count += 1
	return count


# ---- host simulation and the followers ---------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not _is_host():
		return
	_tick += 1
	var send: bool = _tick % SEND_EVERY_TICKS == 0
	for entry: Dictionary in entries:
		if bool(entry["settled"]) or str(entry["kind"]) != KIND_ARM:
			continue
		var id: String = entry["id"]
		var body: RigidBody3D = _nodes.get(id) as RigidBody3D
		if body == null:
			continue
		_ages[id] = float(_ages.get(id, 0.0)) + delta
		entry["t"] = KillRemains.pack(body.global_transform)
		if body.sleeping or float(_ages[id]) >= SETTLE_SECONDS:
			_settle_here(entry)
			if _has_peers():
				_apply_settled.rpc(id, entry["t"])
		elif send and _has_peers():
			_apply_pose.rpc(id, entry["t"])


func _process(delta: float) -> void:
	if _is_host():
		return
	var weight: float = clampf(delta * FOLLOW_RATE, 0.0, 1.0)
	for id: String in _targets:
		var node: Node3D = _nodes.get(id) as Node3D
		if node != null:
			node.global_transform = node.global_transform.interpolate_with(_targets[id], weight)


@rpc("authority", "call_remote", "unreliable_ordered")
func _apply_pose(id: String, packed: Array) -> void:
	var at: Variant = KillRemains.unpack(packed)
	if at == null or not _nodes.has(id) or _is_settled(id):
		return
	_targets[id] = at as Transform3D


@rpc("authority", "call_remote", "reliable")
func _apply_settled(id: String, packed: Array) -> void:
	var at: Variant = KillRemains.unpack(packed)
	if at == null:
		return
	for entry: Dictionary in entries:
		if entry["id"] == id:
			entry["t"] = packed.duplicate()
			_settle_here(entry)
			return
	if _valid_id(id) and _early_settles.size() < MAX_ENTRIES:
		_early_settles[id] = packed.duplicate()


## Stops an arm where its entry says it lies (both sides), with a small splat under it.
func _settle_here(entry: Dictionary) -> void:
	var id: String = entry["id"]
	entry["settled"] = true
	_targets.erase(id)
	_ages.erase(id)
	var body: RigidBody3D = _nodes.get(id) as RigidBody3D
	if body == null:
		return
	body.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	body.freeze = true
	body.global_transform = KillRemains.unpack(entry["t"]) as Transform3D
	_add_splat(body)


func _is_settled(id: String) -> bool:
	for entry: Dictionary in entries:
		if entry["id"] == id:
			return bool(entry["settled"])
	return true


## Over the limit: the oldest live remains are frozen and lose their shape (they stay where they are, drawn).
func _enforce_limit() -> void:
	var extra: int = live_count() - MAX_LIVE
	for entry: Dictionary in entries:
		if extra <= 0:
			return
		if bool(entry["inert"]):
			continue
		entry["inert"] = true
		extra -= 1
		_make_inert(entry)


func _make_inert(entry: Dictionary) -> void:
	var body: RigidBody3D = _nodes.get(entry["id"]) as RigidBody3D
	if body == null:
		return
	if not bool(entry["settled"]):
		entry["t"] = KillRemains.pack(body.global_transform)
		entry["settled"] = true
		_targets.erase(entry["id"])
	body.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	body.freeze = true
	for child: Node in body.get_children():
		if child is CollisionShape3D:
			(child as CollisionShape3D).disabled = true


# ---- building --------------------------------------------------------------------------------------------------

## The node for an entry, added under this store. `fresh` is a remain made now (a pool grows); false = from a save.
func _build(entry: Dictionary, fresh: bool) -> Node3D:
	var at: Variant = KillRemains.unpack(entry["t"])
	if at == null:
		return null
	var node: Node3D = null
	if entry["kind"] == KIND_ARM:
		node = _build_arm(entry)
	else:
		node = _build_corpse(entry, fresh)
	if node == null:
		return null
	node.name = str(entry["id"])
	add_child(node)
	node.global_transform = at as Transform3D
	if node is PhysicsBody3D:
		(node as PhysicsBody3D).reset_physics_interpolation()
	_nodes[str(entry["id"])] = node
	if bool(entry["settled"]) and node is RigidBody3D:
		_add_splat(node)
	if bool(entry["inert"]):
		_make_inert(entry)
	return node


func _build_arm(entry: Dictionary) -> Node3D:
	var donor: KillBody = KillBody.create(int(entry["ch"]))
	var piece: Array = KillPieces.arm_of(donor, int(entry["side"]))
	donor.free()
	if piece.is_empty():
		return null
	var mesh: ArrayMesh = piece[0]
	var shoulder: Vector3 = piece[1]
	var centre: Vector3 = piece[2]
	var body: RigidBody3D = RigidBody3D.new()
	body.mass = ARM_MASS
	# Debris: it lands on the level and nothing else bumps into it (players walk through, monsters too).
	body.collision_layer = 0
	body.collision_mask = 1
	body.continuous_cd = true
	body.can_sleep = true
	var simulated: bool = _is_host() and not bool(entry["settled"])
	body.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC if not _is_host() else RigidBody3D.FREEZE_MODE_STATIC
	body.freeze = not simulated
	# The body's origin is the arm's centre: the mesh is shifted so that point sits at the origin.
	var look: MeshInstance3D = MeshInstance3D.new()
	look.name = "Mesh"
	look.mesh = mesh
	look.position = -centre
	body.add_child(look)
	# Two capsules, upper arm and forearm with the hand, so the bent arm lies on the floor the way it looks.
	var elbow: Vector3 = piece[3]
	var hand_end: Vector3 = piece[4]
	for segment: Array in [[shoulder, elbow], [elbow, hand_end]]:
		var from: Vector3 = (segment[0] as Vector3) - centre
		var to: Vector3 = (segment[1] as Vector3) - centre
		if from.distance_to(to) < 0.05:
			continue
		var shape: CollisionShape3D = CollisionShape3D.new()
		var capsule: CapsuleShape3D = CapsuleShape3D.new()
		capsule.radius = ARM_RADIUS
		capsule.height = from.distance_to(to) + ARM_RADIUS * 2.0
		shape.shape = capsule
		shape.position = (from + to) * 0.5
		shape.basis = Basis(Quaternion(Vector3.UP, (to - from).normalized()))
		body.add_child(shape)
	var cap: MeshInstance3D = MeshInstance3D.new()
	cap.name = "Stump"
	var cap_mesh: BoxMesh = BoxMesh.new()
	cap_mesh.size = KillBody.STUMP_SIZE * 0.9
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = KillBody.STUMP_COLOR
	cap_mesh.material = material
	cap.mesh = cap_mesh
	cap.position = shoulder - centre
	body.add_child(cap)
	return body


## Where a fresh arm goes in the world: the cut mesh (skeleton space, upper arm at rest) moved with the body's upper arm
## as it is now, so the piece starts exactly where the arm was. Its origin is the piece's centre.
static func arm_transform_from(body: KillBody, side: int) -> Transform3D:
	var piece: Array = KillPieces.arm_of(body, side)
	var space: Transform3D = body.skeleton.global_transform
	var upper: int = body.pose.part_bone(KillPose.arm_part(side)) if body.pose != null else -1
	if upper >= 0:
		space = space * body.pose.final_pose(body.skeleton, upper) * body.skeleton.get_bone_global_rest(upper).affine_inverse()
	if piece.is_empty():
		return space
	return space * Transform3D(Basis.IDENTITY, piece[2] as Vector3)


func _build_corpse(entry: Dictionary, fresh: bool) -> Node3D:
	var holder: Node3D = Node3D.new()
	var corpse: KillBody = KillBody.corpse(int(entry["ch"]), int(entry["side"]))
	holder.add_child(corpse)
	var seed_value: int = hash(str(entry["id"]))
	KillVfx.pool(holder, BODY_POOL_AT, BODY_POOL_RADIUS, 2.5 if fresh else 0.0, seed_value)
	return holder


func _add_splat(body: Node3D) -> void:
	if body.has_node(^"Splat"):
		return
	var at: Vector3 = body.global_position
	var splat: Decal = KillVfx.pool(self, Vector3.ZERO, ARM_SPLAT_RADIUS, 0.8, hash(str(body.name)))
	splat.name = "Splat_" + str(body.name)
	splat.global_position = Vector3(at.x, at.y - 0.05, at.z)
	# A marker that the splat exists (on rebuilds and on the host's settle).
	var marker: Node = Node.new()
	marker.name = "Splat"
	body.add_child(marker)


# ---- saving and the whole list ------------------------------------------------------------------------------------

func get_state() -> Dictionary:
	var list: Array = []
	for entry: Dictionary in entries:
		list.append(entry.duplicate(true))
	return {"remains": list}


## Host: the world is put back as a save had it (an empty or missing list clears every remain); everybody follows.
func set_state(state: Dictionary) -> void:
	var list: Variant = state.get("remains", [])
	var valid: Array[Dictionary] = KillRemains.read_list(list)
	_replace_all(valid)
	if _is_host() and _has_peers():
		_apply_all.rpc(_packed_list())


@rpc("any_peer", "call_remote", "reliable")
func _request_all() -> void:
	if not multiplayer.is_server():
		return
	var asker: int = multiplayer.get_remote_sender_id()
	if asker > 0:
		_apply_all.rpc_id(asker, _packed_list())


@rpc("authority", "call_remote", "reliable")
func _apply_all(list: Array) -> void:
	_replace_all(KillRemains.read_list(list))


func _packed_list() -> Array:
	var list: Array = []
	for entry: Dictionary in entries:
		list.append(entry.duplicate(true))
	return list


func _replace_all(list: Array[Dictionary]) -> void:
	# Out of the tree at once, so the rebuilt nodes get the same names (a splat's seed is its remain's name).
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_nodes.clear()
	_targets.clear()
	_ages.clear()
	entries.clear()
	for entry: Dictionary in list:
		if has_entry(str(entry["id"])):
			continue
		# A remain still flying when the list was taken lands again on the host; elsewhere it follows the host.
		var node: Node3D = _build(entry, false)
		if node != null:
			entries.append(entry)
	_enforce_limit()
	remains_changed.emit()


## The entries of an untrusted list that are whole and sane (a save file, a message).
static func read_list(list: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not list is Array:
		return result
	# A list longer than the cap keeps its first entries (never drops them all).
	for item: Variant in (list as Array).slice(0, MAX_ENTRIES):
		if not item is Dictionary:
			continue
		var entry: Dictionary = item as Dictionary
		var id: Variant = entry.get("id")
		var kind: Variant = entry.get("kind")
		var character: Variant = entry.get("ch")
		var side: Variant = entry.get("side")
		if not (id is String and kind is String and (character is int or character is float) and (side is int or side is float)):
			continue
		if not _valid_id(id as String) or not (kind in [KIND_ARM, KIND_CORPSE]):
			continue
		var ch: int = int(character)
		var arm: int = int(side)
		if ch < 0 or ch >= PlayerRegistry.CHARACTERS.size() or arm < 0 or arm > 1:
			continue
		if KillRemains.unpack(entry.get("t")) == null:
			continue
		result.append({"id": id, "kind": kind, "ch": ch, "side": arm, "t": (entry["t"] as Array).duplicate(),
			"settled": bool(entry.get("settled", true)), "inert": bool(entry.get("inert", false))})
	return result


static func _valid_id(id: String) -> bool:
	return not id.is_empty() and id.length() <= MAX_ID_LENGTH and id.is_valid_identifier()


static func pack(at: Transform3D) -> Array:
	var b: Basis = at.basis
	return [b.x.x, b.x.y, b.x.z, b.y.x, b.y.y, b.y.z, b.z.x, b.z.y, b.z.z, at.origin.x, at.origin.y, at.origin.z]


## The transform of `pack`, or null when the data is not 12 finite numbers of a sane size.
static func unpack(data: Variant) -> Variant:
	if not data is Array or (data as Array).size() != 12:
		return null
	var values: PackedFloat64Array = PackedFloat64Array()
	for value: Variant in data as Array:
		if not (value is float or value is int) or not is_finite(float(value)) or absf(float(value)) > KillEvent.MAX_COORD:
			return null
		values.append(float(value))
	var basis: Basis = Basis(Vector3(values[0], values[1], values[2]), Vector3(values[3], values[4], values[5]), Vector3(values[6], values[7], values[8]))
	if absf(basis.determinant()) < 0.0001:
		return null
	return Transform3D(basis, Vector3(values[9], values[10], values[11]))


func _is_host() -> bool:
	return not multiplayer.has_multiplayer_peer() or multiplayer.is_server()


func _has_peers() -> bool:
	return multiplayer.has_multiplayer_peer() and not multiplayer.get_peers().is_empty()
