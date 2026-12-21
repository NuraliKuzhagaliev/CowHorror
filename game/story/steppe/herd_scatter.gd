class_name HerdScatter
extends Node
## Chapter 1, the herd on the road when she comes through it (owner, 2026-12-22): the cows in her way are thrown aside by
## her flesh legs and fall with real physics (a rigid body each, the same push on every peer), lie a while on their
## side and get up where they fell; the ones near her shy off with a moo. Also her flicker at the watch points. The host
## decides who is thrown and where it comes to rest; every peer plays the flight itself.

## A cow this near her body (and not behind her) is thrown by her legs; one this near shies off.
const TOSS_REACH: float = 5.5
const SHY_REACH: float = 12.0
## The throw: speed off to the side, up, and the spin about her own length (m/s, m/s, rad/s).
const TOSS_SIDE_SPEED: float = 9.0
const TOSS_UP_SPEED: float = 5.5
const TOSS_SPIN: float = 5.0
const COW_MASS: float = 450.0
## The flight lasts this long; then the host says where she lies (every peer had its own physics until then).
const FLIGHT_SECONDS: float = 2.6
const LIE_SECONDS: float = 3.0
const GET_UP_SECONDS: float = 0.9
const SHY_METRES: float = 3.5
const SHY_SECONDS: float = 1.3
## The herd stands on the embankment above this height (the road); the cows below are in the field.
const ROAD_HEIGHT: float = 4.5
## Flicker at a watch point: after she was looked at so long; blinks over so many seconds.
const FLICKER_AFTER: float = 2.6
const FLICKER_SECONDS: float = 0.9
const FLICKER_BLINKS: Array[float] = [0.0, 0.12, 0.2, 0.34, 0.42, 0.58, 0.64, 0.78]

var cow: N1Zorka
var stage: CowStage
var herd: Array[HerdCow] = []
## For tests and the bot: how many cows were thrown and how many shied.
var thrown: int = 0
var shied: int = 0

var _done_with: Dictionary[HerdCow, bool] = {}
var _homes: Dictionary[int, Transform3D] = {}


static func create(parent: Node, the_cow: N1Zorka, the_stage: CowStage, the_herd: Array[HerdCow]) -> HerdScatter:
	var scatter: HerdScatter = HerdScatter.new()
	# Named before it is added: it has RPCs (docs/PROJECT_CONTEXT.md, language session).
	scatter.name = "HerdScatter"
	scatter.cow = the_cow
	scatter.stage = the_stage
	scatter.herd = the_herd
	parent.add_child(scatter)
	return scatter


## Host: from now on the cows know where they stood (a retry puts them back there) and her rim light shows them.
func remember() -> void:
	_remember_homes.rpc()
	# Her own body passes the herd: they are thrown out of her way, not walls.
	for one: HerdCow in herd:
		for body: Node in one.find_children("*", "StaticBody3D", true, false):
			cow.add_collision_exception_with(body as PhysicsBody3D)


## Host, every tick while she runs: the cows at her legs fly aside, the ones near her shy off. Returns the cow thrown
## this tick (her legs grab at it), or null.
func scatter_around() -> HerdCow:
	var ahead: Vector3 = (-cow.global_basis.z * Vector3(1.0, 0.0, 1.0)).normalized()
	var flung: HerdCow = null
	for one: HerdCow in herd:
		if _done_with.has(one) or not one.visible:
			continue
		var to: Vector3 = (one.global_position - cow.global_position) * Vector3(1.0, 0.0, 1.0)
		if absf(one.global_position.y - cow.global_position.y) > 3.0:
			continue
		if to.length() < TOSS_REACH and to.dot(ahead) > -1.0:
			_done_with[one] = true
			thrown += 1
			var side: Vector3 = ahead.cross(Vector3.UP) * (1.0 if to.cross(ahead).y < 0.0 else -1.0)
			var push: Vector3 = (side * TOSS_SIDE_SPEED + ahead * TOSS_SIDE_SPEED * 0.35) + Vector3.UP * TOSS_UP_SPEED
			var spin: Vector3 = ahead * TOSS_SPIN * (1.0 if side.dot(ahead.cross(Vector3.UP)) > 0.0 else -1.0)
			_toss.rpc(herd.find(one), push, spin)
			_settle_later(herd.find(one))
			flung = one
		elif to.length() < SHY_REACH and not _in_her_way(to, ahead):
			_done_with[one] = true
			shied += 1
			_shy.rpc(herd.find(one), to.normalized() * SHY_METRES)
	return flung


## A cow ahead of her and near her line is left standing until her legs reach it: it is thrown, not shied off.
static func _in_her_way(to: Vector3, ahead: Vector3) -> bool:
	return to.dot(ahead) > 0.0 and absf(to.cross(ahead).y) < TOSS_REACH


## Host: a peer joined in the middle of it: where the herd stood and where every cow is now.
func send_state(peer_id: int) -> void:
	if _homes.is_empty():
		return
	_remember_homes.rpc_id(peer_id)
	var poses: Array = []
	for one: HerdCow in herd:
		poses.append(one.global_transform)
	_place_all.rpc_id(peer_id, poses)


## A joining peer: every cow where the host has her now (lying, standing, thrown aside).
@rpc("authority", "call_remote", "reliable")
func _place_all(poses: Array) -> void:
	if poses.size() != herd.size():
		return
	for index: int in herd.size():
		if poses[index] is Transform3D and (poses[index] as Transform3D).origin.is_finite():
			_stop_moving(herd[index])
			herd[index].global_transform = poses[index] as Transform3D
			if herd[index].global_basis.y.dot(Vector3.UP) < 0.9:
				# Down on the host's side: she gets up here too, as she does there.
				_get_up(herd[index], herd[index].global_transform, 0.0)


## Host: as before the herd was ever disturbed (a retry, behind the black card).
func reset() -> void:
	_done_with.clear()
	thrown = 0
	shied = 0
	_restore.rpc()
	for one: HerdCow in herd:
		for body: Node in one.find_children("*", "StaticBody3D", true, false):
			cow.remove_collision_exception_with(body as PhysicsBody3D)


# ---- the flicker at a watch point ---------------------------------------------------------------------------

## Host: she blinks out where she stands, in front of their eyes (every peer), and is gone.
func flicker_away() -> void:
	_flicker.rpc()
	await get_tree().create_timer(FLICKER_SECONDS).timeout
	# A wish made meanwhile (the story wants her somewhere else now) stays: she comes there unseen.
	if is_inside_tree():
		stage.vanish()


@rpc("authority", "call_local", "reliable")
func _flicker() -> void:
	var body: Node3D = cow.form
	if body == null:
		return
	for index: int in FLICKER_BLINKS.size():
		get_tree().create_timer(FLICKER_BLINKS[index]).timeout.connect(func() -> void:
			if is_instance_valid(body):
				body.visible = index % 2 == 1)
	get_tree().create_timer(FLICKER_SECONDS + 0.05).timeout.connect(func() -> void:
		if is_instance_valid(body):
			body.visible = true)


# ---- every peer ---------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _remember_homes() -> void:
	if not _homes.is_empty():
		return
	for index: int in herd.size():
		_homes[index] = herd[index].global_transform
		var one: HerdCow = herd[index]
		# Her rim light (it reaches only figures) shows the cows she throws, in the dark of the road.
		FigureLight.mark(one)


@rpc("authority", "call_local", "reliable")
func _restore() -> void:
	for index: int in _homes:
		var one: HerdCow = _cow(index)
		if one == null:
			continue
		_stop_moving(one)
		one.global_transform = _homes[index]
		one.visible = true
		_solid(one, true)
	if cow.form != null:
		cow.form.visible = true


## Thrown: a rigid body takes the cow, with the host's push and spin; it flies, falls and rolls as it will.
@rpc("authority", "call_local", "reliable")
func _toss(index: int, push: Vector3, spin: Vector3) -> void:
	var one: HerdCow = _cow(index)
	if one == null or not push.is_finite() or not spin.is_finite() or push.length() > 40.0 or spin.length() > 40.0:
		return
	_stop_moving(one)
	_solid(one, false)
	one.call(&"_apply_moo")
	Sfx.play_at(one, "hit_wood", one.global_position + Vector3.UP, 4.0, 0.55, 45.0)
	var flight: RigidBody3D = _flight_for(one)
	flight.linear_velocity = push
	flight.angular_velocity = spin
	flight.body_entered.connect(func(_other: Node) -> void:
		if flight.linear_velocity.length() > 3.0:
			Sfx.play_at(flight, "hit_wood", flight.global_position, 2.0, 0.45, 40.0), CONNECT_ONE_SHOT)


## A rigid body the size of the cow's own box, holding the cow, where the cow stands.
func _flight_for(one: HerdCow) -> RigidBody3D:
	var flight: RigidBody3D = RigidBody3D.new()
	flight.name = "Flight"
	flight.mass = COW_MASS
	flight.collision_layer = 0
	flight.collision_mask = 1
	flight.continuous_cd = true
	flight.contact_monitor = true
	flight.max_contacts_reported = 2
	var ground_feel: PhysicsMaterial = PhysicsMaterial.new()
	ground_feel.friction = 0.9
	ground_feel.bounce = 0.15
	flight.physics_material_override = ground_feel
	var home: Node = one.get_parent()
	home.add_child(flight)
	flight.global_transform = one.global_transform
	for node: Node in one.find_children("*", "CollisionShape3D", true, false):
		var source: CollisionShape3D = node as CollisionShape3D
		var shape: CollisionShape3D = CollisionShape3D.new()
		shape.shape = source.shape
		flight.add_child(shape)
		shape.transform = one.global_transform.affine_inverse() * source.global_transform
	one.set_meta(&"flight_home", home)
	one.set_meta(&"flight", flight)
	one.reparent(flight, true)
	# Whatever the other cows and the ground do to her, she never pushes them or the players.
	for other: HerdCow in herd:
		for body: Node in other.find_children("*", "StaticBody3D", true, false):
			flight.add_collision_exception_with(body as PhysicsBody3D)
	return flight


## Host: when the flight is over, every peer puts the cow where the host's came to rest.
func _settle_later(index: int) -> void:
	await get_tree().create_timer(FLIGHT_SECONDS).timeout
	var one: HerdCow = _cow(index)
	if not is_inside_tree() or one == null or not one.has_meta(&"flight"):
		return
	_land.rpc(index, one.global_transform)


## She lies where she came down, then gets up on her legs, the way she faces.
@rpc("authority", "call_local", "reliable")
func _land(index: int, lying: Transform3D) -> void:
	var one: HerdCow = _cow(index)
	if one == null or not lying.origin.is_finite():
		return
	_drop_flight(one)
	one.global_transform = lying
	_get_up(one, lying, LIE_SECONDS)


## Lying so, after `wait` seconds she gets up on her legs, the way she faces, and is solid again.
func _get_up(one: HerdCow, lying: Transform3D, wait: float) -> void:
	var forward: Vector3 = (-lying.basis.z * Vector3(1.0, 0.0, 1.0))
	if forward.length() < 0.1:
		forward = (lying.basis.y * Vector3(1.0, 0.0, 1.0))
	var standing: Basis = Basis.looking_at(forward.normalized() if forward.length() > 0.01 else Vector3.FORWARD, Vector3.UP)
	var feet: Vector3 = _ground(one, lying.origin)
	var tween: Tween = _tween_of(one)
	tween.tween_interval(maxf(wait, 0.01))
	tween.tween_method(func(part: float) -> void:
		one.global_basis = lying.basis.orthonormalized().slerp(standing, part)
		one.global_position = lying.origin.lerp(feet, part), 0.0, 1.0, GET_UP_SECONDS)
	tween.tween_callback(func() -> void: _solid(one, true))


## Shies away from her at a trot, with a moo.
@rpc("authority", "call_local", "reliable")
func _shy(index: int, away: Vector3) -> void:
	var one: HerdCow = _cow(index)
	if one == null or not away.is_finite() or away.length() > 10.0:
		return
	one.call(&"_apply_moo")
	var from: Vector3 = one.global_position
	var to: Vector3 = _ground(one, from + away)
	var tween: Tween = _tween_of(one)
	tween.tween_method(func(part: float) -> void: one.global_position = from.lerp(to, part), 0.0, 1.0, SHY_SECONDS).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


## A cow of the herd by its place in the herd (the same on every peer; its node path changes while it flies).
func _cow(index: int) -> HerdCow:
	return herd[index] if index >= 0 and index < herd.size() and is_instance_valid(herd[index]) else null


## Whatever moves the cow now (a tween, a flight) stops, and she is back under her own parent.
func _stop_moving(one: HerdCow) -> void:
	for tween: Tween in one.get_meta(&"tweens", []) as Array:
		if tween.is_valid():
			tween.kill()
	one.set_meta(&"tweens", [])
	_drop_flight(one)


func _drop_flight(one: HerdCow) -> void:
	if not one.has_meta(&"flight"):
		return
	var flight: RigidBody3D = one.get_meta(&"flight") as RigidBody3D
	var home: Node = one.get_meta(&"flight_home") as Node
	one.remove_meta(&"flight")
	one.remove_meta(&"flight_home")
	if is_instance_valid(home):
		one.reparent(home, true)
	if is_instance_valid(flight):
		flight.queue_free()


func _tween_of(one: HerdCow) -> Tween:
	var tween: Tween = one.create_tween()
	var tweens: Array = (one.get_meta(&"tweens", []) as Array).filter(func(old: Tween) -> bool: return old.is_valid())
	tweens.append(tween)
	one.set_meta(&"tweens", tweens)
	return tween


static func _solid(one: HerdCow, solid: bool) -> void:
	for node: Node in one.find_children("*", "CollisionShape3D", true, false):
		(node as CollisionShape3D).set_deferred(&"disabled", not solid)


## The ground under a point (or the point itself where there is none).
static func _ground(one: Node3D, at: Vector3) -> Vector3:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 4.0, at + Vector3.DOWN * 8.0, 1)
	var skip: Array[RID] = []
	for body: Node in one.find_children("*", "StaticBody3D", true, false):
		skip.append((body as StaticBody3D).get_rid())
	ray.exclude = skip
	var hit: Dictionary = one.get_world_3d().direct_space_state.intersect_ray(ray)
	return hit["position"] as Vector3 if not hit.is_empty() else at
