class_name TreeLoss
extends Node3D
## How the friend is lost behind the lone tree (chapter 1, the owner's change 21 of 2026-12-23). Nobody sees it: he stands
## behind the trunk in the thickest of the fog and films, the others mend their bikes, and when they have done it he
## screams. What is left lies there from then on: his torn right hand, a piece of his jacket, the blood, and the camcorder,
## which fell and went on recording. His body is not here (it lies in the cow barn of the farm).
##
## The host says `scream`, and every peer plays the same seconds from the same numbers. Built with the level: the scene
## itself loads nothing. The story asks `has_fallen` and `is_over`.

signal finished

## The clock of the scene (seconds): the cry for help, the blow that cuts it off (from then on he is gone), the voice
## dies away, over.
const FALL_AT: float = 1.5
const CUT_AT: float = 4.4
const TOTAL: float = 5.0
const CRY: String = "arman_take_run"
const BLOW: String = "arman_take_hit"
const BLOW_SOUND: String = "res://assets/audio/sfx/cow/cow_kill_hit_1.wav"
## His cries carry well over the way to the bikes.
const VOICE_UNIT: float = 24.0
const REACH: float = 300.0

## The right arm (`KillPose.arm_part`): the hand with the camcorder.
const ARM_SIDE: int = 0
## Stands in for a character index in the cache of cut pieces (`KillBody.create_from`).
const PIECE_KEY: int = -5
## Where the camcorder lies, from where he stood: on into the field and to the side. It looks back at that place.
const CAMERA_ON: float = 1.5
const CAMERA_ASIDE: float = 1.1
const CAMERA_HEIGHT: float = 0.12
const CAMERA_ROLL: float = 0.45
const CAMERA_LOOK_UP: float = 0.45
const FALL_SECONDS: float = 0.55
const FALL_HEIGHT: float = 0.5
## The piece of the jacket, from where he stood, on the other side.
const CLOTH_ON: float = 0.35
const CLOTH_ASIDE: float = -1.0
## The yellow windbreaker, and where it is soaked.
const CLOTH: Color = Color(0.86, 0.6, 0.1)
const SOAKED: Color = Color(0.27, 0.05, 0.03)
const CLOTH_CELL: float = 0.12
## The torn outline: which cells of the piece are left, a row a line.
const CLOTH_CUT: Array[String] = ["..##.#", ".#####", "######", "#####.", ".####.", "..#..."]
## Pools of blood: from where he stood (aside, on into the field), radius.
const POOLS: Array[Vector3] = [Vector3(0.1, 0.5, 0.95), Vector3(-0.85, 0.3, 0.4), Vector3(0.75, 1.5, 0.45)]

## His camcorder with its video light: with him on the way, then in the grass.
var camcorder: ArmanCamcorder
var lamp_on: bool = false
var is_running: bool = false
var is_over: bool = false
var clock: float = 0.0
var friend: RoadFriend
## Where he stands behind the trunk (on the ground), and the way on from the bikes into the field, flat.
var spot: Vector3
var on: Vector3

var _arm: Node3D
var _cloth: MeshInstance3D
var _hand_in_arm: Vector3 = Vector3.ZERO
var _shoulder_in_arm: Vector3 = Vector3.ZERO
var _fallen: bool = false
var _drop_from: Transform3D
var _voice: AudioStreamPlayer3D
var _cutting: bool = false


static func create(level: Node3D, of_friend: RoadFriend, at: Vector3, from_the_bikes: Vector3) -> TreeLoss:
	var made: TreeLoss = TreeLoss.new()
	# Named before it is added: it has RPCs (docs/PROJECT_CONTEXT.md, language session).
	made.name = "TreeLoss"
	made.friend = of_friend
	made.spot = at
	made.on = (from_the_bikes * Vector3(1.0, 0.0, 1.0)).normalized()
	level.add_child(made)
	return made


func _ready() -> void:
	_build_arm()
	_build_cloth()
	camcorder = ArmanCamcorder.new()
	camcorder.name = "Camcorder"
	add_child(camcorder)
	friend.carry_camera(camcorder)
	_warm_up()
	set_process(false)


# ---- the host -------------------------------------------------------------------------------------------------------

func scream() -> void:
	if multiplayer.is_server() and not is_running and not is_over:
		_apply_scream.rpc()


## His camcorder's light.
func set_lamp(lit: bool) -> void:
	_apply_lamp.rpc(lit)


## Past it already (a checkpoint).
func skip_to_end() -> void:
	_apply_over.rpc()


## Brings a peer that joins now up to date.
func send_state(peer_id: int) -> void:
	_apply_lamp.rpc_id(peer_id, lamp_on)
	if is_over or _fallen:
		_apply_over.rpc_id(peer_id)
	elif is_running:
		_apply_scream.rpc_id(peer_id)


## He is gone, and the camcorder lies in the grass.
func has_fallen() -> bool:
	return _fallen


# ---- every peer -----------------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_lamp(lit: bool) -> void:
	lamp_on = lit
	camcorder.set_light(lit)


@rpc("authority", "call_local", "reliable")
func _apply_scream() -> void:
	is_running = true
	clock = 0.0
	_cutting = false
	_cry(CRY)
	set_process(true)


@rpc("authority", "call_local", "reliable")
func _apply_over() -> void:
	if not _fallen:
		_fall()
	camcorder.global_transform = camera_rest()
	_end()


func _process(delta: float) -> void:
	advance(delta)


## One step of the scene (a test drives it by hand).
func advance(delta: float) -> void:
	if not is_running:
		return
	clock += delta
	if clock >= FALL_AT and not _fallen:
		_drop_from = camcorder.global_transform
		_fall()
		_cry(BLOW)
		_play(BLOW_SOUND, 2.0, 12.0)
	if _fallen:
		_move_camera(clampf((clock - FALL_AT) / FALL_SECONDS, 0.0, 1.0))
	if clock >= CUT_AT and not _cutting:
		_cutting = true
		_cut_voice()
	if clock >= TOTAL:
		_end()


func _end() -> void:
	var was_running: bool = is_running
	is_running = false
	is_over = true
	set_process(false)
	if was_running:
		finished.emit()


## Gone from one moment to the next, where nobody can see it; what he had with him stays.
func _fall() -> void:
	_fallen = true
	friend.give_to_scene()
	friend.carry_camera(null)
	friend.visible = false
	(friend.get_node(^"Solid") as AnimatableBody3D).collision_layer = 0
	_leave_remains()


## Out of his hand, over and into the grass.
func _move_camera(t: float) -> void:
	var flying: Transform3D = _drop_from.interpolate_with(camera_rest(), t)
	flying.basis = flying.basis * Basis(Vector3.RIGHT, (1.0 - t) * 4.0)
	flying.origin.y += sin(t * PI) * FALL_HEIGHT
	camcorder.global_transform = flying


# ---- what is left ---------------------------------------------------------------------------------------------------

## A place by where he stood: `aside` to the right of the way on, `further` along it, on the ground.
func beside(aside: float, further: float) -> Vector3:
	return grounded(spot + on.cross(Vector3.UP) * aside + on * further)


## Where the camcorder lies: tipped on its side, its lens back at the place where he stood.
func camera_rest() -> Transform3D:
	var at: Vector3 = beside(CAMERA_ASIDE, CAMERA_ON) + Vector3.UP * CAMERA_HEIGHT
	var facing: Transform3D = Transform3D(Basis.IDENTITY, at).looking_at(spot + Vector3.UP * CAMERA_LOOK_UP, Vector3.UP)
	facing.basis = facing.basis * Basis(Vector3.FORWARD, CAMERA_ROLL)
	return facing


func _leave_remains() -> void:
	_arm.visible = true
	_arm.global_transform = _arm_rest()
	_cloth.visible = true
	_cloth.global_position = beside(CLOTH_ASIDE, CLOTH_ON) + Vector3.UP * 0.02
	_cloth.rotation.y = 0.7
	for index: int in POOLS.size():
		var pool: Decal = KillVfx.pool(self, Vector3.ZERO, POOLS[index].z, 0.0, 7 + index)
		# On sloping ground: a thick box, and nothing drawn from far away.
		pool.size.y = 0.5
		pool.global_position = beside(POOLS[index].x, POOLS[index].y)
		pool.distance_fade_enabled = true
		pool.distance_fade_begin = 45.0
		pool.distance_fade_length = 10.0


## The arm lies flat behind the camcorder (never in its picture), the hand under it.
func _arm_rest() -> Transform3D:
	var rest: Transform3D = camera_rest()
	var behind: Vector3 = (rest.basis.z * Vector3(1.0, 0.0, 1.0)).normalized()
	var along: Vector3 = (_shoulder_in_arm - _hand_in_arm).normalized()
	var lying: Basis = Basis(Quaternion(along, behind)) if along.length() > 0.01 else Basis.IDENTITY
	var hand: Vector3 = rest.origin - lying * _hand_in_arm
	return Transform3D(lying, Vector3(hand.x, grounded(hand).y + 0.07, hand.z))


# ---- building -------------------------------------------------------------------------------------------------------

func _build_arm() -> void:
	_arm = Node3D.new()
	_arm.name = "TornArm"
	_arm.visible = false
	add_child(_arm)
	var donor: KillBody = KillBody.create_from(ArmanNpc.MODEL, PIECE_KEY)
	var piece: Array = KillPieces.arm_of(donor, ARM_SIDE)
	donor.free()
	if piece.is_empty():
		push_warning("TreeLoss: the friend's arm could not be cut out")
		return
	var look: MeshInstance3D = MeshInstance3D.new()
	look.name = "Mesh"
	look.mesh = piece[0] as ArrayMesh
	look.position = -(piece[2] as Vector3)
	_arm.add_child(look)
	var cap: MeshInstance3D = _raw_end()
	_shoulder_in_arm = (piece[1] as Vector3) - (piece[2] as Vector3)
	_hand_in_arm = (piece[4] as Vector3) - (piece[2] as Vector3)
	cap.position = _shoulder_in_arm
	_arm.add_child(cap)


## The raw flesh where the arm was torn off.
func _raw_end() -> MeshInstance3D:
	var cap: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = KillBody.STUMP_SIZE * 0.9
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = KillBody.STUMP_COLOR
	box.material = material
	cap.mesh = box
	return cap


func _build_cloth() -> void:
	_cloth = MeshInstance3D.new()
	_cloth.name = "JacketPiece"
	_cloth.mesh = cloth_mesh()
	_cloth.visible = false
	add_child(_cloth)
	PsxMaterial.apply_to(_cloth)


## A torn, crumpled piece of the yellow jacket, soaked along one edge.
static func cloth_mesh() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for row: int in CLOTH_CUT.size():
		for column: int in CLOTH_CUT[row].length():
			if CLOTH_CUT[row][column] != "#":
				continue
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var x: int = column + corner.x
				var z: int = row + corner.y
				tool.set_color(CLOTH.lerp(SOAKED, smoothstep(3.2, 5.4, float(z) + 0.8 * sin(x * 2.1))))
				tool.add_vertex(_fold(x, z))
	tool.generate_normals()
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.95
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(material)
	return tool.commit()


## Where a corner of the cloth lies: folds, and an edge that is not straight.
static func _fold(x: int, z: int) -> Vector3:
	var lift: float = 0.035 + 0.025 * sin(x * 1.9 + z * 0.8) + 0.018 * sin(z * 2.7)
	return Vector3((x - 3.0) * CLOTH_CELL + 0.03 * sin(z * 4.1 + x), maxf(lift, 0.0), (z - 3.0) * CLOTH_CELL + 0.03 * sin(x * 3.3))


## One of everything that first appears at the blow is already there, under the ground: the graphics card prepares it
## with the level and not in the middle of the scene (it was a freeze of 70 ms).
func _warm_up() -> void:
	var held: Node3D = Node3D.new()
	held.name = "WarmUp"
	add_child(held)
	held.global_position = spot + Vector3.DOWN * 1.5
	held.add_child(_raw_end())
	KillVfx.warm_up(held)
	KillVfx.pool(held, Vector3.ZERO, 0.2, 0.0, 7)
	var cloth: MeshInstance3D = _cloth.duplicate() as MeshInstance3D
	cloth.visible = true
	held.add_child(cloth)


## A point put on the ground (asked from the physics).
func grounded(at: Vector3) -> Vector3:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 4.0, at + Vector3.DOWN * 8.0, 1)
	var skip: Array[RID] = [(friend.get_node(^"Solid") as AnimatableBody3D).get_rid()]
	for player: Player in Graybox.players(get_tree()):
		skip.append(player.get_rid())
	query.exclude = skip
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	return Vector3(at.x, (hit["position"] as Vector3).y, at.z) if not hit.is_empty() else at


# ---- sound ----------------------------------------------------------------------------------------------------------

## His voice from behind the tree, in the language of the game.
func _cry(line: String) -> void:
	if _voice != null and is_instance_valid(_voice):
		_voice.queue_free()
	var path: String = voice_path(line)
	if path != "":
		_voice = _play(path, 6.0, VOICE_UNIT)
		_voice.bus = Settings.BUS_VOICE


## The file of one of his lines in the language of the game, else in English ("" when there is none).
static func voice_path(line: String) -> String:
	for locale: String in [TranslationServer.get_locale().left(2), "en"]:
		var path: String = DialogueDirector.VOICE_FOLDER % [locale, line]
		if ResourceLoader.exists(path):
			return path
	return ""


## In the middle of it.
func _cut_voice() -> void:
	if _voice == null or not is_instance_valid(_voice):
		return
	var cut: Tween = _voice.create_tween()
	cut.tween_property(_voice, ^"volume_db", -60.0, 0.25)
	cut.tween_callback(_voice.queue_free)


func _play(path: String, volume_db: float, unit: float) -> AudioStreamPlayer3D:
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.stream = load(path) as AudioStream
	speaker.volume_db = volume_db
	speaker.unit_size = unit
	speaker.max_distance = REACH
	speaker.bus = Settings.BUS_SFX
	speaker.finished.connect(speaker.queue_free)
	add_child(speaker)
	speaker.global_position = spot + Vector3.UP * 1.5
	speaker.play()
	return speaker
