class_name BodySeparation
extends RefCounted
## Keeps a player and a monster (the cow, the farmer) from standing inside each other, softly: whichever of the two is
## simulated on this peer (the monster on the host, the player on its owner) drops the part of its velocity that goes
## into the other one and slides back out at a capped speed. Both stay ordinary CharacterBody3D moves, so walls still
## stop them: nobody is pushed through a wall, and a monster never sticks on a player the way a hard collision between
## two kinematic bodies can make it.
##
## The zone is the monster's collision box footprint grown by the player's radius, but never wider than the monster's
## catch range (minus a margin) from its middle: the cow's box is 2.8 m long and she gores at 1.5 m from her middle,
## so a full-size zone would keep every player out of her reach.

## The player capsule's radius (game/player/player.tscn).
const PLAYER_RADIUS: float = 0.3
## The zone ends this far inside the catch range, so a player at the zone's edge can always be caught.
const CATCH_MARGIN: float = 0.05
## The fastest a body slides back out (m/s): a nudge, never a shove.
const PUSH_SPEED: float = 3.0
## Further apart than this (flat metres between middles) nothing is checked.
const NEAR: float = 4.0


## The flat push (world, metres) that takes a point out of a monster's zone; zero when it is outside. `half` is the
## monster's half footprint (x across, y along its length), `reach` its catch range, `monster` its transform.
static func way_out(point: Vector3, monster: Transform3D, half: Vector2, reach: float) -> Vector3:
	var local: Vector3 = monster.affine_inverse() * point
	var cap: float = maxf(reach - CATCH_MARGIN, 0.0)
	var zone: Vector2 = Vector2(minf(half.x + PLAYER_RADIUS, cap), minf(half.y + PLAYER_RADIUS, cap))
	var across: float = zone.x - absf(local.x)
	var along: float = zone.y - absf(local.z)
	if across <= 0.0 or along <= 0.0:
		return Vector3.ZERO
	var out: Vector3
	if across < along:
		out = Vector3(signf(local.x) if absf(local.x) > 0.0001 else 1.0, 0.0, 0.0) * across
	else:
		out = Vector3(0.0, 0.0, signf(local.z) if absf(local.z) > 0.0001 else 1.0) * along
	var world: Vector3 = monster.basis * out
	return Vector3(world.x, 0.0, world.z)


## `velocity` of a body that must leave a zone along `push` (world, the way out for this body): the part going further
## in is dropped and the push is added, capped at PUSH_SPEED.
static func slide_out(velocity: Vector3, push: Vector3, delta: float) -> Vector3:
	var depth: float = push.length()
	if depth <= 0.0 or delta <= 0.0:
		return velocity
	var normal: Vector3 = push / depth
	var inward: float = velocity.dot(normal)
	if inward < 0.0:
		velocity -= normal * inward
	return velocity + normal * minf(depth / delta, PUSH_SPEED)


## A monster's half footprint (x across, y along) from its box collider, or zero if it has none.
static func footprint(monster: Node3D) -> Vector2:
	for child: Node in monster.get_children():
		var shape: CollisionShape3D = child as CollisionShape3D
		if shape != null and shape.shape is BoxShape3D and not shape.disabled:
			var size: Vector3 = (shape.shape as BoxShape3D).size
			return Vector2(size.x, size.z) / 2.0
	return Vector2.ZERO


## True for a player a monster keeps off: alive, standing in the world (not hidden, not in a vehicle).
static func is_solid_player(player: Player) -> bool:
	return is_instance_valid(player) and not player.is_dead and not player.hiding.is_in_spot() and not player.is_riding()


## Whether a monster keeps players off at all: not while it holds a caught player (the kill scene brings the two
## together on purpose) and not while it is out of the world.
static func is_solid_monster(monster: Zorka) -> bool:
	return monster != null and monster.is_inside_tree() and monster.collision_layer != 0 and monster.state != Zorka.State.HOLD


## Host: the monster's velocity with every solid player's zone respected (the monster slides off them).
static func keep_monster_off_players(monster: Zorka, velocity: Vector3, delta: float) -> Vector3:
	if not is_solid_monster(monster):
		return velocity
	var half: Vector2 = footprint(monster)
	for node: Node in monster.get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if not is_solid_player(player) or _flat(player.global_position - monster.global_position) > NEAR:
			continue
		var push: Vector3 = way_out(player.global_position, monster.global_transform, half, monster.attack_range)
		velocity = slide_out(velocity, -push, delta)
	return velocity


## Owner: the player's velocity with every monster's zone respected (the player slides off them).
static func keep_player_off_monsters(player: Player, velocity: Vector3, delta: float) -> Vector3:
	for node: Node in player.get_tree().get_nodes_in_group(&"monsters"):
		var monster: Zorka = node as Zorka
		if not is_solid_monster(monster):
			continue
		if _flat(player.global_position - monster.global_position) > NEAR:
			continue
		var push: Vector3 = way_out(player.global_position, monster.global_transform, footprint(monster), monster.attack_range)
		velocity = slide_out(velocity, push, delta)
	return velocity


static func _flat(offset: Vector3) -> float:
	return Vector2(offset.x, offset.z).length()
