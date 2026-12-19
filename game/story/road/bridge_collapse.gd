class_name BridgeCollapse
extends Node
## The narrow edge of the broken bridge: as the first one walks along it, the pieces of the edge the artist left
## for this break off and fall into the river, with dust, a crash and a jolt of the camera for whoever is close.
## Nobody can die of it: the pieces carry nothing, the walls along the hole stay. The host decides; all show it.

signal collapsed

## Model coordinates: whoever is on the deck past this line, between these X, sets it off.
const TRIGGER_X: Vector2 = Vector2(1498.0, 1508.0)
const TRIGGER_Z: Vector2 = Vector2(-11.5, 5.0)
const DECK_Y: float = 8.0
const CHUNKS: String = "bridge_fall_chunk_*"
## Seconds between one piece letting go and the next.
const STAGGER: float = 0.18
const FALL_SECONDS: float = 2.2
const GRAVITY: float = 9.8
const SHAKE_REACH: float = 12.0
const SHAKE: float = 0.7

var has_fallen: bool = false

var _chunks: Array[Node3D] = []
var _dust: Array[CPUParticles3D] = []
var _narrator: StoryNarrator
var _clock: float = 0.0


static func create(level: Node3D, narrator: StoryNarrator) -> BridgeCollapse:
	var made: BridgeCollapse = BridgeCollapse.new()
	made.name = "BridgeCollapse"
	made._narrator = narrator
	for node: Node in (level.get_node(^"RiversideFar") as Node3D).find_children(CHUNKS, "", true, false):
		made._chunks.append(node as Node3D)
	# In walking order, so the break runs along ahead of the walker.
	made._chunks.sort_custom(func(a: Node3D, b: Node3D) -> bool: return String(a.name) < String(b.name))
	level.add_child(made)
	return made


func _ready() -> void:
	set_process(false)
	for chunk: Node3D in _chunks:
		_dust.append(_make_dust())
	set_physics_process(multiplayer.is_server())
	multiplayer.peer_connected.connect(_on_peer)


func chunks() -> Array[Node3D]:
	return _chunks


func _on_peer(peer_id: int) -> void:
	if multiplayer.is_server() and has_fallen:
		_apply_gone.rpc_id(peer_id)


func _physics_process(_delta: float) -> void:
	if has_fallen:
		return
	var model: Transform3D = Transform3D(Basis(Vector3.UP, RiversideKit.TURN), RiversideKit.OFFSET).affine_inverse()
	for player: Player in Graybox.players(get_tree()):
		var at: Vector3 = model * player.global_position
		if at.y > DECK_Y and at.x > TRIGGER_X.x and at.x < TRIGGER_X.y and at.z > TRIGGER_Z.x and at.z < TRIGGER_Z.y:
			var edge: Vector3 = _chunks[_chunks.size() / 2].global_position
			_apply_fall.rpc()
			_narrator.cue(AiSfx.file("bridge_break"), edge + Vector3.DOWN * 3.0, 6.0, 1.0, 100.0)
			_narrator.player_line("FR_BRIDGE", player.global_position)
			return


@rpc("authority", "call_local", "reliable")
func _apply_fall() -> void:
	has_fallen = true
	_clock = 0.0
	set_process(true)
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player.is_multiplayer_authority() and player.global_position.distance_to(_chunks[0].global_position) < SHAKE_REACH:
			player.shake(SHAKE)
	collapsed.emit()


@rpc("authority", "call_remote", "reliable")
func _apply_gone() -> void:
	has_fallen = true
	for chunk: Node3D in _chunks:
		chunk.visible = false


func _process(delta: float) -> void:
	var before: float = _clock
	_clock += delta
	var falling: bool = false
	for index: int in _chunks.size():
		var chunk: Node3D = _chunks[index]
		var now: float = _clock - index * STAGGER
		if now < FALL_SECONDS:
			falling = true
		if now <= 0.0 or not chunk.visible:
			continue
		if before - index * STAGGER <= 0.0:
			_dust[index].global_position = chunk.global_position
			_dust[index].emitting = true
		var step: float = now - maxf(before - index * STAGGER, 0.0)
		# Down, out over the hole (towards -X of the model) and turning over.
		chunk.global_position += (Vector3.DOWN * GRAVITY * now + Vector3.LEFT.rotated(Vector3.UP, RiversideKit.TURN) * 0.6) * step
		chunk.rotate_object_local(Vector3.BACK, 2.4 * step)
		chunk.visible = now < FALL_SECONDS
	if not falling:
		set_process(false)


## A short burst of concrete dust where a piece broke off: one for each piece, made with the level (making the first one
## in the middle of the fall froze the picture).
func _make_dust() -> CPUParticles3D:
	var dust: CPUParticles3D = CPUParticles3D.new()
	var grain: QuadMesh = QuadMesh.new()
	grain.size = Vector2(0.14, 0.14)
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.albedo_color = Color(0.42, 0.4, 0.37)
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	grain.material = look
	dust.mesh = grain
	dust.amount = 28
	dust.lifetime = 1.1
	dust.one_shot = true
	dust.explosiveness = 0.9
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	dust.emission_sphere_radius = 0.35
	dust.direction = Vector3.UP
	dust.spread = 80.0
	dust.initial_velocity_min = 0.4
	dust.initial_velocity_max = 1.6
	dust.gravity = Vector3(0.0, -2.5, 0.0)
	dust.emitting = false
	add_child(dust)
	return dust
