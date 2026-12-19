class_name CarcassHeads
extends Node
## The cowshed: nine dead cows lie in the stalls. When somebody comes in their heads turn to the nearest player, hold the
## look and drop again (the artist's note in docs/ASSETS_farm.md). Every peer turns them for itself. Noise in there
## makes them moo, and that the farmer hears (the owner's script).

## Host only.
signal mooed(at: Vector3)

const TURN_SECONDS: float = 0.4
const LOOK_SECONDS: float = 1.6
const QUIET_SECONDS: Vector2 = Vector2(9.0, 18.0)
const FIRST_AFTER: float = 1.2
## Noise at least this wide, made in the shed, wakes them; then they are silent for a while.
const MOO_FROM: float = 8.0
const MOO_EVERY: float = 20.0

var _heads: Array[Node3D] = []
var _rest: Array[Quaternion] = []
var _box: AABB
var _next: float = FIRST_AFTER
var _moo_quiet: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _listening: bool = false


static func create(level: Node3D, farm: Node3D) -> CarcassHeads:
	var heads: CarcassHeads = CarcassHeads.new()
	heads.name = "CarcassHeads"
	for node: Node in farm.find_children("cow_carcass_*_head", "Node3D", true, false):
		heads._heads.append(node as Node3D)
		heads._rest.append((node as Node3D).quaternion)
	var zone: Node3D = farm.find_child("zone_cowshed_heads", true, false) as Node3D
	var half: Vector3 = zone.global_basis.get_scale()
	heads._box = AABB(zone.global_position - half, half * 2.0)
	level.add_child(heads)
	return heads


func _process(delta: float) -> void:
	if not _listening and NoiseSystem.current != null and multiplayer.is_server():
		_listening = true
		NoiseSystem.current.noise_made.connect(_on_noise)
	_moo_quiet = maxf(_moo_quiet - delta, 0.0)
	var near: Player = null
	for player: Player in Graybox.players(get_tree()):
		if _box.has_point(player.global_position) and (near == null or player.is_multiplayer_authority()):
			near = player
	if near == null:
		_next = FIRST_AFTER
		return
	_next -= delta
	if _next <= 0.0:
		_next = _rng.randf_range(QUIET_SECONDS.x, QUIET_SECONDS.y)
		look_at_point(near.global_position + Vector3.UP * 1.5)


## All of them turn to a point and back.
func look_at_point(point: Vector3) -> void:
	for index: int in _heads.size():
		var head: Node3D = _heads[index]
		var tween: Tween = head.create_tween()
		tween.tween_property(head, "quaternion", facing(head, point), TURN_SECONDS).set_trans(Tween.TRANS_CUBIC)
		tween.tween_interval(LOOK_SECONDS)
		tween.tween_property(head, "quaternion", _rest[index], TURN_SECONDS * 2.0)


## The turn of a head (its snout is local +X) that points it at `point`.
static func facing(head: Node3D, point: Vector3) -> Quaternion:
	var parent: Node3D = head.get_parent() as Node3D
	var ahead: Vector3 = (parent.global_transform.affine_inverse() * point - head.position).normalized()
	var side: Vector3 = ahead.cross(Vector3.UP).normalized()
	return Basis(ahead, side.cross(ahead), side).get_rotation_quaternion()


func _on_noise(at: Vector3, radius: float, _kind: int, _source_peer: int) -> void:
	if radius >= MOO_FROM and _moo_quiet <= 0.0 and _box.has_point(at):
		_moo_quiet = MOO_EVERY
		mooed.emit(at)
