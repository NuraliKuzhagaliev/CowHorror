class_name FearBush
extends Node3D
## The thorn bushes behind the lone tree, where the blood leads (the owner's script of 2026-12-25, scene 9). Nobody goes in
## there: the closer somebody comes, the more their own hands shake, and at the edge they stop. That is the story's word
## for it; the body that stops them is a real thicket. The same on every peer; the host asks who dares (`daring`).

const TEXTURE: Texture2D = preload("res://assets/steppe/models/env_steppe_loc03_tex_thornbush.png")
## The thicket: its bushes on an arc so wide, each so big, and how near one gets to it.
const HALF: float = 4.4
const COUNT: int = 9
const SIZE: Vector2 = Vector2(2.3, 1.7)
const EDGE: float = 2.0
const TREMBLE_FROM: float = 1.6
const TREMBLE: float = 0.1
const TREMBLE_EVERY: float = 0.3

## Every peer: from the scream on it frightens.
var is_dreadful: bool = false

var _wall: StaticBody3D
var _clock: float = 0.0


## `at`: the middle of the thicket on the ground; `on`: the way that leads into it, flat.
static func create(level: Node, at: Vector3, on: Vector3, ground: Callable) -> FearBush:
	var made: FearBush = FearBush.new()
	made.name = "FearBush"
	level.add_child(made)
	made.global_position = at
	made.rotation.y = PathWalker.yaw_of(on)
	made._plant(ground)
	return made


func _plant(ground: Callable) -> void:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 417
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_texture = TEXTURE
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.roughness = 1.0
	for index: int in COUNT:
		var aside: float = lerpf(-HALF, HALF, float(index) / (COUNT - 1))
		var size: Vector2 = SIZE * random.randf_range(0.85, 1.2)
		var foot: Vector3 = ground.call(to_global(Vector3(aside, 0.0, random.randf_range(-0.2, 1.2))))
		for turn: int in 3:
			var quad: QuadMesh = QuadMesh.new()
			quad.size = size
			quad.material = material
			var leaf: MeshInstance3D = MeshInstance3D.new()
			leaf.mesh = quad
			add_child(leaf)
			leaf.global_position = foot + Vector3.UP * (size.y * 0.46)
			leaf.rotation.y = random.randf() * TAU + turn * PI / 3.0
	_wall = StaticBody3D.new()
	_wall.collision_layer = 0
	_wall.collision_mask = 0
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(HALF * 2.0 + 2.0, 6.0, EDGE * 2.0)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	_wall.add_child(shape)
	add_child(_wall)


## Every peer: now they know what is in there.
func frighten(on: bool) -> void:
	is_dreadful = on
	_wall.collision_layer = 1 if on else 0


## How far from the edge of the thicket somebody stands (metres; 0 at it).
func distance_of(at: Vector3) -> float:
	var local: Vector3 = to_local(at)
	return Vector2(maxf(absf(local.x) - HALF - 1.0, 0.0), maxf(absf(local.z) - EDGE, 0.0)).length()


## Host: somebody who is right at its edge.
func daring(team: Array[Player]) -> Player:
	for player: Player in team:
		if is_dreadful and distance_of(player.global_position) < 0.75:
			return player
	return null


func _process(delta: float) -> void:
	_clock -= delta
	if not is_dreadful or _clock > 0.0:
		return
	_clock = TREMBLE_EVERY
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority() and not player.is_dead:
			var near: float = 1.0 - clampf(distance_of(player.global_position) / TREMBLE_FROM, 0.0, 1.0)
			if near > 0.0:
				player.shake(TREMBLE * near)
