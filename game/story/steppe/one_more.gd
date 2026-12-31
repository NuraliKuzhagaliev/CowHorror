class_name OneMore
extends Node3D
## The bus stop in the black (docs/SCARES.md S5). When the last lamp has died that of the bus stop burns once more, for half a second
## and without a sound: on the bench sit all who came, as they were put down, in their own clothes, their chins on their chests; and
## one more, with its back to the road. Then it is dark. When the lamp burns for good the bench is empty, and wet where they
## sat: a place for each of them, and one.
##
## The host says when and who; every peer has the bodies ready in the dark from the moment Arman asks for it (`prepare`), so
## that no picture stands still when they are wanted.

const NODE_NAME: String = "OneMore"
const BENCH: String = "env_loc03_busstop_bench"
const SECONDS: float = 0.5
## Between two of them on the bench, and how far it is from the seat to the hips (metres).
const PLACE: float = 0.54
const HIPS_UP: float = 0.1
## The one with its back to us is nearer to the wall, and at the end of the row.
const ENDS: float = 0.62
const SITS_IN: float = -0.05
const STAIN: Vector2 = Vector2(0.4, 0.36)
const WET: Color = Color(0.012, 0.015, 0.02, 1.0)
const GLEAM: Color = Color(0.75, 0.82, 0.85, 0.55)
const SEAT_HIGH: float = 0.45
## Nobody may be nearer to the bench than this (metres).
const KEEPS_OFF: float = 5.0
const STAIN_SEED: int = 406
## It burns brighter than it ever did: they stand fourteen metres off, on the road.
const BRIGHT: float = 2.2

var is_shown: bool = false
## So many wet places are on the bench (0: it is dry).
var wet: int = 0

var _lamps: RoadLamps
var _bodies: Dictionary[int, Node3D] = {}
var _stranger: Stranger
var _stains: Array[MeshInstance3D] = []
var _left: float = 0.0


## `map` has the bench; without one (a test's bare map) nothing is ever shown.
static func create(level: Node, map: Node3D, lamps: RoadLamps) -> OneMore:
	var made: OneMore = OneMore.new()
	# Named before it is added: it has RPCs.
	made.name = NODE_NAME
	made._lamps = lamps
	level.add_child(made)
	made._find_the_bench(map)
	return made


## +X along the bench, +Z from the wall to the road, the origin in the middle of the seat's top.
func _find_the_bench(map: Node3D) -> void:
	var bench: MeshInstance3D = map.find_child(BENCH, true, false) as MeshInstance3D if map != null else null
	if bench == null:
		return
	var box: AABB = bench.global_transform * bench.get_aabb()
	var middle: Vector3 = Vector3(box.get_center().x, box.end.y, box.get_center().z)
	# It stands a little askew, and only its corners know how: the way they are spread most.
	var spread: Vector3 = Vector3.ZERO
	for corner: Vector3 in bench.mesh.get_faces():
		var off: Vector3 = bench.global_transform * corner - middle
		spread += Vector3(off.x * off.x, off.x * off.z, off.z * off.z)
	var turn: float = 0.5 * atan2(2.0 * spread.y, spread.x - spread.z)
	var along: Vector3 = Vector3(cos(turn), 0.0, sin(turn))
	var out: Vector3 = along.cross(Vector3.UP)
	# The road is at the lesser z.
	along = along if out.z < 0.0 else -along
	global_transform = Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)), middle)


# ---- the host -------------------------------------------------------------------------------------------------------

## Host: once, now. `characters`: who came (PlayerRegistry.CHARACTERS); Arman comes with them.
func flash(characters: PackedInt32Array) -> void:
	if multiplayer.is_server() and wet == 0:
		_apply_flash.rpc(characters)


## Host: whoever stands in the shelter would have themselves in their lap: then there is nothing.
func has_room(team: Array[Player]) -> bool:
	return wet == 0 and team.all(func(player: Player) -> bool: return player.global_position.distance_to(global_position) > KEEPS_OFF)


## Host: from now on the lamp burns, without a flicker and without a sound.
func burn() -> void:
	if multiplayer.is_server():
		_apply_burns.rpc()


## Host: a level that begins after it.
func skip(riders: int) -> void:
	if multiplayer.is_server():
		_apply_wet.rpc(riders + 2)


func send_state(peer: int) -> void:
	if wet > 0:
		_apply_wet.rpc_id(peer, wet)


## Whether this player has the bench before their eyes.
func is_seen_by(player: Player) -> bool:
	var view: Transform3D = player.view_transform()
	var to: Vector3 = global_position + Vector3.UP * 0.5 - view.origin
	return to.length() < 40.0 and (-view.basis.z).angle_to(to) < deg_to_rad(38.0)


# ---- every peer -----------------------------------------------------------------------------------------------------

## The bodies, one a frame, unseen: made while everybody looks for the key of their lamp.
func prepare(characters: PackedInt32Array) -> void:
	if wet > 0 or _stranger != null:
		return
	_stranger = Stranger.create(true)
	_stranger.visible = false
	add_child(_stranger)
	for character: int in characters:
		if not is_inside_tree():
			return
		await get_tree().process_frame
		_body_of(character)
	_body_of(PlayerRegistry.CHARACTERS.size())


## A body in the clothes of this character; the number after the last one is Arman's.
func _body_of(character: int) -> Node3D:
	if _bodies.has(character):
		return _bodies[character]
	var scene: PackedScene = Player.BODY_MODELS[character] if character < Player.BODY_MODELS.size() else ArmanNpc.MODEL
	var body: Node3D = scene.instantiate() as Node3D
	var skeleton: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var is_human: bool = HumanRig.is_human(skeleton)
	if is_human:
		HumanRig.prepare(body)
	body.visible = false
	add_child(body)
	PsxMaterial.apply_to(body)
	HeroLook.dress(body)
	var players: Array[Node] = body.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty() and (players[0] as AnimationPlayer).has_animation(&"idle"):
		(players[0] as AnimationPlayer).play(&"idle")
		(players[0] as AnimationPlayer).speed_scale = 0.0
	var pose: SlumpedPose = SlumpedPose.new()
	pose.aside = 0.16 if character % 2 == 0 else -0.12
	pose.hangs = 0.62 + 0.09 * (character % 3)
	skeleton.add_child(pose)
	pose.setup(skeleton, is_human)
	# Timur's own rig faces the other way.
	body.rotation.y = 0.0 if is_human else PI
	_bodies[character] = body
	return body


static func _hips(body: Node3D) -> float:
	var skeleton: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	return (body.global_transform.affine_inverse() * skeleton.global_transform * skeleton.get_bone_global_rest(skeleton.find_bone("hips"))).origin.y


## The places along the bench: everybody who came in a row, the one more at its end.
static func places(count: int) -> PackedFloat32Array:
	var out: PackedFloat32Array = []
	var width: float = PLACE * (count - 1) + ENDS
	for index: int in count:
		out.append(PLACE * index - width * 0.5)
	out.append(width * 0.5)
	return out


@rpc("authority", "call_local", "reliable")
func _apply_flash(characters: PackedInt32Array) -> void:
	if characters.size() > PlayerRegistry.CHARACTERS.size() or is_shown:
		return
	if _stranger == null:
		prepare([])
	var row: Array[Node3D] = []
	for character: int in characters:
		if character >= 0 and character < PlayerRegistry.CHARACTERS.size():
			row.append(_body_of(character))
	row.append(_body_of(PlayerRegistry.CHARACTERS.size()))
	var along: PackedFloat32Array = places(row.size())
	for index: int in row.size():
		row[index].position = Vector3(along[index], HIPS_UP - _hips(row[index]), SITS_IN)
		row[index].visible = true
	_stranger.rotation.y = PI
	_stranger.position = Vector3(along[row.size()], HIPS_UP - _hips(_stranger), SITS_IN + 0.1)
	_stranger.visible = true
	is_shown = true
	_left = SECONDS
	_lamps.put(RoadLamps.BUS_STOP, true)
	_lamps.shine(RoadLamps.BUS_STOP, BRIGHT)
	_soak(row.size() + 1)


func _process(delta: float) -> void:
	if not is_shown:
		return
	_left -= delta
	if _left <= 0.0:
		is_shown = false
		_lamps.put(RoadLamps.BUS_STOP, false)
		_leave()


func _leave() -> void:
	for body: Node3D in _bodies.values():
		body.queue_free()
	_bodies.clear()
	if _stranger != null:
		_stranger.queue_free()
		_stranger = null


@rpc("authority", "call_local", "reliable")
func _apply_wet(count: int) -> void:
	if wet == 0:
		_leave()
		_soak(clampi(count, 1, PlayerRegistry.CHARACTERS.size() + 2))


@rpc("authority", "call_local", "reliable")
func _apply_burns() -> void:
	_lamps.put(RoadLamps.BUS_STOP, true)
	_lamps.shine(RoadLamps.BUS_STOP, 1.0)


## A wet place for each who sat there, with a run of it over the edge.
func _soak(count: int) -> void:
	wet = count
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = STAIN_SEED
	var along: PackedFloat32Array = places(count - 1)
	var dark: StandardMaterial3D = _water(WET)
	var gleam: StandardMaterial3D = _water(GLEAM)
	for at: float in along:
		var off: float = rng.randf_range(-0.03, 0.03)
		var size: float = rng.randf_range(0.9, 1.15)
		_stain(Vector3(at, 0.006, off), STAIN * size, dark, rng.randf() * TAU)
		_stain(Vector3(at + 0.05, 0.009, off + 0.03), STAIN * size * 0.42, gleam, rng.randf() * TAU)
		# It has run over the edge and lies on the concrete.
		var below: Vector3 = Vector3(at + off, -SEAT_HIGH, 0.3 + rng.randf_range(0.0, 0.12))
		if is_inside_tree():
			var ground: float = RoadFriend.floor_height(get_world_3d(), to_global(below), SEAT_HIGH * 0.7, 0.4)
			below.y = ground - global_position.y if not is_nan(ground) else below.y
		_stain(below + Vector3.UP * 0.012, STAIN * size * 1.5, dark, rng.randf() * TAU)
		_stain(below + Vector3(0.06, 0.016, 0.05), STAIN * size * 0.5, gleam, rng.randf() * TAU)


func _stain(at: Vector3, size: Vector2, look: StandardMaterial3D, turn: float) -> void:
	var quad: PlaneMesh = PlaneMesh.new()
	quad.size = size
	quad.material = look
	var stain: MeshInstance3D = MeshInstance3D.new()
	stain.mesh = quad
	stain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stain.position = at
	stain.rotation.y = turn
	add_child(stain)
	_stains.append(stain)


static func _water(colour: Color) -> StandardMaterial3D:
	var water: StandardMaterial3D = StandardMaterial3D.new()
	water.albedo_texture = preload("res://assets/weather/textures/tex_dust_cloud.png")
	water.albedo_color = colour
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	water.roughness = 0.1
	return water
