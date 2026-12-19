class_name BodySeparation
extends RefCounted
## Keeps a player and a monster (the cow, the farmer) from standing inside each other, softly: whichever of the two is
## simulated on this peer (the monster on the host, the player on its owner) stops moving into the other one and slides
## back out at a capped speed. Both stay ordinary CharacterBody3D moves, so walls still stop them: nobody is pushed, so
## nobody goes through a wall, and a monster never sticks on a player the way two hard kinematic bodies can.
##
## The zone round a monster is its collision box footprint grown by the player's radius, so the player's eye never gets
## inside her. While she hunts (chase, wind-up, charge) the zone is also cut to a circle a little inside her catch range,
## from any side: the cow's box is up to 3.15 m long but she gores at 1.5 m from her middle, so a box-sized zone would
## keep every player out of her reach. Then at her very ends a player can stand a few centimetres inside her box, but
## only where she can catch him, and a catch hands the view to the kill scene.

## The player capsule's radius (game/player/player.tscn).
const PLAYER_RADIUS: float = 0.3
## While she hunts the zone ends this far inside the catch range, so a player at its edge can always be caught.
const CATCH_MARGIN: float = 0.05
## The fastest a body slides back out (m/s): a nudge, never a shove.
const PUSH_SPEED: float = 3.0
## Within this of the zone's edge the move inward is already stopped, so a body at the edge rests there instead of
## stepping in and being pushed out every other tick.
const EDGE_SKIN: float = 0.03
## Further apart than this (flat metres between middles) nothing is checked.
const NEAR: float = 4.0
## States in which the zone gives way to the catch.
const HUNTING: Array[Zorka.State] = [Zorka.State.CHASE, Zorka.State.WINDUP, Zorka.State.CHARGE]


## The way out of a monster's zone for a point (world): xyz the flat outward direction, w how deep the point is (from
## -EDGE_SKIN at the edge's skin up); Vector4.ZERO when it is clear. `half` is the monster's half footprint (x across,
## y along its length), `cap` the radius the zone is cut to (INF for none).
static func exit(point: Vector3, monster: Transform3D, half: Vector2, cap: float) -> Vector4:
	var local: Vector3 = monster.affine_inverse() * point
	var flat: Vector2 = Vector2(local.x, local.z)
	var box: Vector2 = half + Vector2(PLAYER_RADIUS, PLAYER_RADIUS)
	var across: float = box.x - absf(flat.x)
	var along: float = box.y - absf(flat.y)
	var radial: float = cap - flat.length()
	var depth: float = minf(minf(across, along), radial)
	if depth <= -EDGE_SKIN:
		return Vector4.ZERO
	var out: Vector3
	if radial <= across and radial <= along:
		out = Vector3(flat.x, 0.0, flat.y).normalized() if flat.length() > 0.0001 else Vector3.BACK
	elif across < along:
		out = Vector3(signf(flat.x) if absf(flat.x) > 0.0001 else 1.0, 0.0, 0.0)
	else:
		out = Vector3(0.0, 0.0, signf(flat.y) if absf(flat.y) > 0.0001 else 1.0)
	var world: Vector3 = monster.basis * out
	world = Vector3(world.x, 0.0, world.z).normalized()
	return Vector4(world.x, world.y, world.z, depth)


## `velocity` of a body at a zone's edge or in it: the part going further in (against `way`, the body's own way out)
## is dropped, and if it is inside, the push out is added, capped at PUSH_SPEED.
static func slide_out(velocity: Vector3, way: Vector4, delta: float) -> Vector3:
	if way == Vector4.ZERO or delta <= 0.0:
		return velocity
	var normal: Vector3 = Vector3(way.x, way.y, way.z)
	var inward: float = velocity.dot(normal)
	if inward < 0.0:
		velocity -= normal * inward
	if way.w > 0.0:
		velocity += normal * minf(way.w / delta, PUSH_SPEED)
	return velocity


## The velocity a body keeps after a move the separation changed: what it wanted, slid along what it hit (so a push a
## wall soaked up is not handed back as speed into the other body), with the vertical part the move left.
static func after_move(body: CharacterBody3D, wanted: Vector3) -> Vector3:
	var kept: Vector3 = Vector3(wanted.x, 0.0, wanted.z)
	for i: int in body.get_slide_collision_count():
		var normal: Vector3 = body.get_slide_collision(i).get_normal()
		normal = Vector3(normal.x, 0.0, normal.z)
		if normal.length() > 0.01:
			normal = normal.normalized()
			kept -= normal * minf(kept.dot(normal), 0.0)
	return Vector3(kept.x, body.velocity.y, kept.z)


## A monster's half footprint (x across, y along) from its box collider, or zero if it has none.
static func footprint(monster: Node3D) -> Vector2:
	for child: Node in monster.get_children():
		var shape: CollisionShape3D = child as CollisionShape3D
		if shape != null and shape.shape is BoxShape3D and not shape.disabled:
			var size: Vector3 = (shape.shape as BoxShape3D).size
			return Vector2(size.x, size.z) / 2.0
	return Vector2.ZERO


## The circle a monster's zone is cut to: inside its catch range while it hunts, none otherwise.
static func cap_of(monster: Zorka) -> float:
	return monster.attack_range - CATCH_MARGIN if monster.state in HUNTING else INF


## Whether a monster keeps players off at all: not while it holds a caught player (the kill scene brings the two
## together on purpose) and not while it is out of the world.
static func is_solid_monster(monster: Zorka) -> bool:
	return monster != null and monster.is_inside_tree() and monster.collision_layer != 0 and monster.state != Zorka.State.HOLD


## True for a player a monster keeps off: alive, standing in the world (not hidden, climbing or in a vehicle).
static func is_solid_player(player: Player) -> bool:
	return (
		is_instance_valid(player) and not player.is_dead and player.carrier == null and not player.is_climbing
		and not player.hiding.is_in_spot() and not player.is_riding()
	)


## Whether the two are near enough to matter: within NEAR flat and on the same level (a floor above or a cellar below
## is not in the way; the same height gap the catch uses).
static func is_near(player: Node3D, monster: Node3D) -> bool:
	var offset: Vector3 = player.global_position - monster.global_position
	return Vector2(offset.x, offset.z).length() <= NEAR and absf(offset.y) < Zorka.MAX_HEIGHT_GAP


## Host: the monster's velocity with every solid player's zone respected (the monster slides off them).
static func keep_monster_off_players(monster: Zorka, velocity: Vector3, delta: float) -> Vector3:
	if not is_solid_monster(monster):
		return velocity
	var half: Vector2 = footprint(monster)
	var cap: float = cap_of(monster)
	for node: Node in monster.get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if not is_solid_player(player) or not is_near(player, monster):
			continue
		var way: Vector4 = exit(player.global_position, monster.global_transform, half, cap)
		velocity = slide_out(velocity, Vector4(-way.x, -way.y, -way.z, way.w), delta)
	return velocity


## Owner: the player's velocity with every monster's zone respected (the player slides off them).
static func keep_player_off_monsters(player: Player, velocity: Vector3, delta: float) -> Vector3:
	if not is_solid_player(player):
		return velocity
	for node: Node in player.get_tree().get_nodes_in_group(&"monsters"):
		var monster: Zorka = node as Zorka
		if not is_solid_monster(monster) or not is_near(player, monster):
			continue
		var way: Vector4 = exit(player.global_position, monster.global_transform, footprint(monster), cap_of(monster))
		velocity = slide_out(velocity, way, delta)
	return velocity
