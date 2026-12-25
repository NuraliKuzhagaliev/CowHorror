class_name ThrownAway
extends RigidBody3D
## A thing of no more use that somebody threw away (an empty lighter, a dead flashlight): it falls, clinks and stays
## where it lies. Only for the eye: every peer drops its own, nothing can be done with it and nothing bumps into it.

## It stops being a physics body after this long, once it lies still.
const SETTLES_AFTER: float = 6.0
const STILL_SPEED: float = 0.2
const CLINK_SPEED: float = 0.5
const CLINK_EVERY: float = 0.14
const TOSS_SPEED: float = 2.2

var _sound: String = ""
var _age: float = 0.0
var _next_clink: float = 0.0


## Where a thing thrown by this player lies: in the level, and it goes with the level. Not among the players: whatever is
## added there is taken for one (Main). Null: nowhere, the player is on the way out.
static func world_of(player: Node) -> Node:
	var players: Node = player.get_parent()
	if players == null:
		return null
	var level: Node = players.get_parent().get_node_or_null(^"Level") if players.get_parent() != null else null
	return level if level != null else players


## Drops a copy of `model` at `at` (world) into `world`, away from `towards` a little.
static func toss(world: Node, model: PackedScene, at: Transform3D, towards: Vector3, sound: String) -> ThrownAway:
	var body: ThrownAway = ThrownAway.new()
	body._sound = sound
	body.mass = 0.2
	body.collision_layer = 0
	body.collision_mask = 1
	body.contact_monitor = true
	body.max_contacts_reported = 2
	body.continuous_cd = true
	var look: Node3D = model.instantiate() as Node3D
	PsxMaterial.apply_to(look)
	body.add_child(look)
	var bounds: AABB = ItemGrip.bounds_of(look)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = bounds.size
	shape.shape = box
	shape.position = bounds.get_center()
	body.add_child(shape)
	world.add_child(body)
	body.global_transform = at.orthonormalized()
	body.linear_velocity = towards.normalized() * TOSS_SPEED + Vector3.UP
	body.angular_velocity = Vector3(4.0, 1.5, 3.0)
	body.body_entered.connect(body._on_hit)
	return body


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > SETTLES_AFTER and linear_velocity.length() < STILL_SPEED:
		freeze = true
		set_physics_process(false)


func _on_hit(_other: Node) -> void:
	var speed: float = linear_velocity.length()
	if _age < _next_clink or speed < CLINK_SPEED:
		return
	_next_clink = _age + CLINK_EVERY
	ItemSounds.play(self, _sound, linear_to_db(clampf(speed * 0.22, 0.05, 0.8)), 16.0)
