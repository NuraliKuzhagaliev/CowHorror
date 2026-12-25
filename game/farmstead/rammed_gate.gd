class_name RammedGate
extends VehicleBreakable
## A gate under a chain that the farmer's truck has to ram (GarageGate, YardGate): every hit but the last dents the two
## leaves and throws the truck back for the next run, the last one tears the chain and flings them open. The host
## counts; every peer shows the same dents.

## A hit counted (on every peer): how many so far.
signal hit(count: int)

## One run is one hit, however often the bumper touches.
const HIT_EVERY: float = 0.7
## Off a gate that holds the truck rolls back with this share of its speed.
const REBOUND: float = 0.4
const OPEN_ANGLE: float = deg_to_rad(86.0)
const OPEN_SECONDS: float = 0.45

var hits: int = 0
## How many hits it takes.
var hits_needed: int = 1
## How far a hit is heard.
var noise: float = 45.0

## Which way each leaf swings out, left and right (1 turns it to the left, seen from above).
var _ways: PackedFloat32Array = [1.0, -1.0]
## Leaf nodes, left and right, each with its dented shapes `_s1` and `_s2` as children.
var _leaves: Array[MeshInstance3D] = []
var _whole: Array[Mesh] = []
var _yaw: PackedFloat32Array = []
var _chain: Node3D
var _torn: Node3D
var _last_hit: float = -10.0


## Takes the two leaves (`<prefix>_L_s0`, `_R_s0`) and the chain (`<chain>`, `<chain>_broken`) out of the map; `size` is
## the wall they make while shut. The node stands at its place already.
func _build(farm: Node3D, prefix: String, chain: String, size: Vector3) -> void:
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position.y = size.y / 2.0
	add_child(shape)
	for side: String in ["L", "R"]:
		var piece: String = "%s_%s_s0" % [prefix, side]
		var at: Transform3D = (farm.find_child(piece, true, false) as Node3D).global_transform
		var leaf: MeshInstance3D = FarmsteadKit.take(farm, piece)
		leaf.transform = Transform3D(at.basis, at.origin - position)
		add_child(leaf)
		_leaves.append(leaf)
		_whole.append(leaf.mesh)
		_yaw.append(leaf.rotation.y)
	_chain = farm.find_child(chain, true, false) as Node3D
	_torn = farm.find_child(chain + "_broken", true, false) as Node3D
	_show()


## The sheets have one face each: from the cab the right leaf would not be there. A leaf that gets its mesh
## back has lost its materials, so this runs with every change of shape.
static func _make_two_sided(leaf: MeshInstance3D) -> void:
	var pieces: Array[Node] = leaf.find_children("*", "MeshInstance3D", true, false)
	pieces.append(leaf)
	for piece: MeshInstance3D in pieces:
		if piece.mesh == null:
			continue
		for surface: int in piece.mesh.get_surface_count():
			var paint: ShaderMaterial = piece.get_active_material(surface) as ShaderMaterial
			if paint != null and not paint.shader.code.contains("cull_disabled"):
				piece.set_surface_override_material(surface, PsxMaterial.two_sided(paint))


func _ready() -> void:
	super._ready()
	multiplayer.peer_connected.connect(_send_state)


func speed_after(speed: float) -> float:
	return super.speed_after(speed) if is_broken or hits + 1 >= hits_needed else -speed * REBOUND


## Host only: one run of the truck. True when it was the last one.
func try_break(speed: float) -> bool:
	var now: float = Time.get_ticks_msec() / 1000.0
	if not multiplayer.is_server() or is_broken or speed < min_speed or now - _last_hit < HIT_EVERY:
		return false
	_last_hit = now
	NoiseSystem.report(global_position, noise, NoiseSystem.Kind.ENGINE)
	_apply_hits.rpc(hits + 1, true)
	return is_broken


func get_state() -> Dictionary:
	return {"hits": hits}


func set_state(state: Dictionary) -> void:
	if multiplayer.is_server():
		var saved: Variant = state.get("hits", 0)
		_apply_hits.rpc(clampi(int(saved), 0, hits_needed) if saved is int or saved is float else 0, false)


func _send_state(peer: int) -> void:
	if multiplayer.is_server() and hits > 0:
		_apply_hits.rpc_id(peer, hits, false)


@rpc("authority", "call_local", "reliable")
func _apply_hits(count: int, live: bool) -> void:
	hits = count
	is_broken = hits >= hits_needed
	collision_layer = 0 if is_broken else 1
	_show()
	if not live:
		return
	_crash()
	Vfx.burst(self, global_position + Vector3(0.1, 1.2, 0.0), Color(1.0, 0.7, 0.3), 18, 5.0, 0.03)
	_swing()
	hit.emit(hits)
	if is_broken:
		broken.emit()


func _crash() -> void:
	Sfx.play_at(self, "slam_metal", global_position + Vector3.UP, 5.0, 0.75 + 0.08 * hits, noise)


## The shape of the leaves and the chain for the count, without movement.
func _show() -> void:
	for index: int in _leaves.size():
		var leaf: MeshInstance3D = _leaves[index]
		leaf.mesh = _whole[index] if hits == 0 else null
		_make_two_sided(leaf)
		for dent: Node in leaf.get_children():
			if dent is Node3D:
				(dent as Node3D).visible = hits > 0 and String(dent.name).ends_with("_s%d" % mini(hits, 2))
		leaf.rotation.y = _yaw[index] + _ways[index] * (OPEN_ANGLE if is_broken else deg_to_rad(1.5 * hits))
	_chain.visible = not is_broken
	_torn.visible = is_broken


func _swing() -> void:
	var tween: Tween = create_tween().set_parallel()
	for index: int in _leaves.size():
		var leaf: MeshInstance3D = _leaves[index]
		var rests: float = leaf.rotation.y
		if is_broken:
			leaf.rotation.y = _yaw[index]
			tween.tween_property(leaf, "rotation:y", rests, OPEN_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		else:
			leaf.rotation.y = rests + _ways[index] * deg_to_rad(5.0 * hits)
			tween.tween_property(leaf, "rotation:y", rests, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
