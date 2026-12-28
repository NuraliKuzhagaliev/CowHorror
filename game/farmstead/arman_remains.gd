class_name ArmanRemains
extends Node3D
## Arman's body as the farmer left it in the open calf pen of the cowshed (the owner, 2026-12-22 and 23): his own model on its back, the arm the
## tentacle took gone at the shoulder, and our own gore hung on his bones (tools/farm/build_arman_gore.py): half the face
## torn off to the skull with the eye out on its nerve, the ribs open, the guts spilled onto the floor, the shin opened to
## the bone. Built alike on every peer from these numbers alone. E on him looks at him (`looked_at`, host).
##
## And somebody was kind to him: a folded blanket lies under his head, a basin stands beside him, his hand has been washed.
## The first time a player sees him the night stands still for a while (`seen`, host).
##
## Children: `KillBody` (lying; feet at this node, head along +Z), `Look` (the prompt), blood pools.

signal looked_at(player: Player)
## Host: somebody has just seen him, once a game.
signal seen(player: Player)

## What somebody finds who has seen him already and looks again, one after another.
const AGAIN: Array[String] = ["FST_ARMAN_COLD", "FST_ARMAN_FLIES", "F2_ARMAN_POCKETS", "F2_ARMAN_ENOUGH"]

## He is seen from so near, by eyes turned to him by at least so much (the cosine), looked for so often (seconds).
const SEEN_WITHIN: float = 7.0
const SEEN_AHEAD: float = 0.8
const SEEN_EVERY: float = 0.25
## Of these at least two are in clear sight: a post of the pen hides one.
const SEEN_BONES: Array[StringName] = [&"head", &"chest", &"shin.r"]
## Then nothing is heard of the night for so long, as far as this from him; and it goes to the heart.
const STILL_SECONDS: float = 7.0
const STILL_REACH: float = 14.0
const FRIGHT: float = 15.0
## What lies under his head and stands beside him (his own space: the head along +Z).
const PILLOW: Vector3 = Vector3(0.46, 0.075, 0.34)
const PILLOW_BEYOND: float = 0.1
const BASIN_BESIDE: Vector3 = Vector3(0.56, 0.0, 0.1)

const GORE: PackedScene = preload("res://assets/models/characters/p5/arman_gore.glb")
## Gore piece (a mesh of the glb) -> the bone it hangs on (any case).
const PIECES: Dictionary[String, String] = {
	"Face": "head", "Chest": "chest", "Belly": "spine", "Shin": "shin.r", "Stump": "shoulder.l",
}
## KillBody's key for a model that is no player's: its cut pieces are cached apart.
const BODY_KEY: int = -5
## The prompt's box round the lying body (local: x across, z along).
const LOOK_SIZE: Vector3 = Vector3(1.0, 0.5, 1.9)
## Blood pools: bone, offset in this node's space, radius.
const POOLS: Array[Array] = [
	[&"chest", Vector3(0.0, 0.0, 0.0), 0.55], [&"head", Vector3(0.12, 0.0, 0.05), 0.3],
	[&"spine", Vector3(0.38, 0.0, 0.0), 0.4], [&"shin.r", Vector3(0.0, 0.0, 0.0), 0.22],
]

var body: KillBody
## Host: he has been seen (saved with the story).
var was_seen: bool = false
var _look_in: float = 0.0
var _still: Node
## Host: how often each player has looked.
var _looks: Dictionary[int, int] = {}
## Host: his clothes are heard no oftener than this (seconds).
const TOUCH_EVERY: float = 0.8
var _quiet_until: float = 0.0


## `feet` on the floor; `yaw` turns the body so that its head lies along the node's +Z.
static func create(parent: Node3D, feet: Vector3, yaw: float) -> ArmanRemains:
	var remains: ArmanRemains = ArmanRemains.new()
	remains.name = "ArmanRemains"
	remains.position = feet
	remains.rotation.y = yaw
	remains.body = KillBody.create_from(ArmanNpc.MODEL, BODY_KEY)
	remains.add_child(remains.body)
	# Not `KillBody.remove_part`: our stump replaces its plain red cap.
	remains.body.pose.remove_part(KillPose.ARM_LEFT)
	remains.body.set_lying(1.0)
	remains.body.freeze_clip()
	remains._put_on_dead_texture()
	remains._hang_gore()
	remains._build_look()
	parent.add_child(remains)
	remains._spill_blood.call_deferred()
	return remains


## The atlas with his wounds (the glb keeps only the usual one), on copies: the materials are shared.
func _put_on_dead_texture() -> void:
	for mesh: MeshInstance3D in body.meshes():
		for surface: int in mesh.mesh.get_surface_count():
			var material: ShaderMaterial = mesh.get_active_material(surface) as ShaderMaterial
			if material == null:
				continue
			var own: ShaderMaterial = material.duplicate() as ShaderMaterial
			own.set_shader_parameter(&"albedo_tex", ArmanNpc.DEAD_TEXTURE)
			mesh.set_surface_override_material(surface, own)


## Each piece was made in the model's own space at rest: under its bone it keeps that place, and the pose moves it.
func _hang_gore() -> void:
	var gore: Node3D = GORE.instantiate() as Node3D
	# The imported material ignores the vertex colours, which are all the gore's colour.
	# On copies: the imported material belongs to the cached scene.
	for node: Node in gore.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		for surface: int in mesh.mesh.get_surface_count():
			var material: StandardMaterial3D = mesh.mesh.surface_get_material(surface) as StandardMaterial3D
			if material != null:
				var own: StandardMaterial3D = material.duplicate() as StandardMaterial3D
				own.vertex_color_use_as_albedo = true
				mesh.set_surface_override_material(surface, own)
	PsxMaterial.apply_to(gore)
	var skeleton: Skeleton3D = body.skeleton
	var rig: Transform3D = MapDoors.in_holder(skeleton, body.model)
	for piece_name: String in PIECES:
		var piece: MeshInstance3D = gore.find_child(piece_name, true, false) as MeshInstance3D
		var bone: int = _bone(skeleton, PIECES[piece_name])
		if piece == null or bone < 0:
			push_warning("ArmanRemains: no piece '%s' or no bone '%s'" % [piece_name, PIECES[piece_name]])
			continue
		var place: Transform3D = MapDoors.in_holder(piece, gore)
		var attachment: BoneAttachment3D = BoneAttachment3D.new()
		attachment.name = "Gore" + piece_name
		attachment.bone_idx = bone
		skeleton.add_child(attachment)
		piece.get_parent().remove_child(piece)
		piece.owner = null
		piece.transform = (rig * skeleton.get_bone_global_rest(bone)).affine_inverse() * place
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		attachment.add_child(piece)
	gore.free()


static func _bone(skeleton: Skeleton3D, bone_name: String) -> int:
	for index: int in skeleton.get_bone_count():
		if skeleton.get_bone_name(index).to_lower() == bone_name:
			return index
	return -1


func _build_look() -> void:
	var spot: StaticBody3D = StaticBody3D.new()
	spot.name = "Look"
	spot.collision_layer = VehicleParts.LAYER
	spot.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = LOOK_SIZE
	shape.shape = box
	shape.position = Vector3(0.0, LOOK_SIZE.y / 2.0, LOOK_SIZE.z / 2.0)
	spot.add_child(shape)
	add_child(spot)
	var use: Interactable = Graybox.add_interactable(spot, "F2_PROMPT_LOOK_ARMAN")
	use.hand = &"take"
	use.interacted.connect(_on_look)


## Pools under him, once his bones are where the pose puts them.
func _spill_blood() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_care_for_him()
	for index: int in POOLS.size():
		var pool: Array = POOLS[index]
		var at: Vector3 = body.bone_position(pool[0])
		at.y = global_position.y
		KillVfx.pool(self, at + global_basis * (pool[1] as Vector3), float(pool[2]), 0.0, 71 + index)


## A blanket folded under his head and the basin his hand was washed in.
func _care_for_him() -> void:
	var head: Vector3 = to_local(body.bone_position(&"head"))
	var pillow: Node3D = FarmThings.blanket(PILLOW, 1)
	pillow.name = "Pillow"
	pillow.position = Vector3(head.x, 0.0, head.z + PILLOW_BEYOND)
	pillow.rotation.y = 0.12
	add_child(pillow)
	var basin: Node3D = FarmThings.basin()
	basin.position = Vector3(head.x + BASIN_BESIDE.x, 0.0, head.z - BASIN_BESIDE.z)
	add_child(basin)


## Host: whether somebody sees him for the first time.
func _physics_process(delta: float) -> void:
	if was_seen or not multiplayer.is_server():
		return
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = SEEN_EVERY
	for player: Player in Graybox.players(get_tree()):
		if _is_seen_by(player):
			was_seen = true
			_apply_seen.rpc()
			if StressDirector.current != null:
				StressDirector.current.add_stress(player.get_multiplayer_authority(), FRIGHT)
			seen.emit(player)
			return


func _is_seen_by(player: Player) -> bool:
	if player.is_asleep or player.carrier != null:
		return false
	var chest: Vector3 = body.bone_position(&"chest")
	if player.global_position.distance_to(chest) > SEEN_WITHIN:
		return false
	var eyes: Transform3D = player.view_transform()
	if (-eyes.basis.z).dot((chest - eyes.origin).normalized()) < SEEN_AHEAD:
		return false
	var clear: int = 0
	for bone: StringName in SEEN_BONES:
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eyes.origin, body.bone_position(bone) + Vector3.UP * 0.1, 1)
		clear += int(get_world_3d().direct_space_state.intersect_ray(ray).is_empty())
	return clear >= 2


## Every peer: whoever is near him hears nothing of the night any more, for a while.
@rpc("authority", "call_local", "reliable")
func _apply_seen() -> void:
	was_seen = true
	var is_near: bool = Graybox.players(get_tree()).any(func(player: Player) -> bool:
		return player.is_multiplayer_authority() and player.global_position.distance_to(global_position) <= STILL_REACH)
	if not is_near or is_instance_valid(_still):
		return
	_still = Node.new()
	_still.add_to_group(MusicDirector.QUIET)
	_still.add_to_group(RiversideAmbience.STILL)
	add_child(_still)
	get_tree().create_timer(STILL_SECONDS, false).timeout.connect(_still.queue_free)


## Host: the first look tells what has happened; whoever looks again finds a little more, and the cloth is heard under
## the hand.
func _on_look(player: Player) -> void:
	if not multiplayer.is_server():
		return
	var peer: int = player.get_multiplayer_authority()
	var before: int = _looks.get(peer, 0)
	_looks[peer] = before + 1
	var now: float = Time.get_ticks_msec() / 1000.0
	if now >= _quiet_until:
		_quiet_until = now + TOUCH_EVERY
		_apply_touched.rpc()
	if before > 0:
		player.show_message(AGAIN[(before - 1) % AGAIN.size()])
	looked_at.emit(player)


@rpc("authority", "call_local", "reliable")
func _apply_touched() -> void:
	WorldSfx.play_at(self, "body_cloth", body.bone_position(&"chest"), -8.0, 0.8, 10.0)
