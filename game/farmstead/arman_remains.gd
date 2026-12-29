class_name ArmanRemains
extends Node3D
## Arman as the farmer hung him up in the basement of the slaughterhouse, opposite the cages (the owner, 2026-12-29): his
## own model by one wrist on a chain, the other arm gone at the shoulder, and our own gore on his bones
## (tools/farm/build_arman_gore.py): half the face torn off, the ribs and the belly open, the shin opened to the bone. The
## wounds are those of an animal, but somebody has hung him there: the game does not say who killed him. He does not move.
## Built alike on every peer from these numbers alone. E on him looks at him (`looked_at`, host).
##
## Whoever wakes in a cage has him before them. The first time a player sees him the night stands still, once for each of
## them, whatever the others have seen (`seen`, host: the first of all). Who slept then, was elsewhere, joined later or had
## the pillar of the fourth cage between has that moment later: the host knows who has had it, over a checkpoint too.
##
## Children: `KillBody` (this node is on the floor under the wrist, +Z the way he faces), `Look` (the prompt), the chain,
## blood pools.

signal looked_at(player: Player)
## Host: somebody has just seen him, once a game.
signal seen(player: Player)
## Host: one more of them has had that moment (`had`).
signal moment_given

## What somebody finds who has seen him already and looks again, one after another.
const AGAIN: Array[String] = ["FST_ARMAN_COLD", "FST_ARMAN_FLIES", "F2_ARMAN_POCKETS", "F2_ARMAN_ENOUGH"]

## He is seen from so near, by eyes turned to him by at least so much (the cosine), looked for so often (seconds).
const SEEN_WITHIN: float = 9.0
const SEEN_AHEAD: float = 0.86
const SEEN_EVERY: float = 0.25
## Whoever is awake down here and has not looked at him in so long (seconds) has their eyes drawn there, for so long.
const DRAWN_AFTER: float = 3.0
const DRAWN_FOR: float = 2.6
const DRAWN_VIEW: float = 44.0
## Then nothing is heard of the night for so long, and it goes to the heart. The broken lamp this near to him (metres)
## burns steadily meanwhile: nobody is shown the dark.
const STILL_SECONDS: float = 7.0
const LAMP_WITHIN: float = 5.0
const FRIGHT: float = 15.0

const GORE: PackedScene = preload("res://assets/models/characters/p5/arman_gore.glb")
## Gore piece (a mesh of the glb) -> the bone it hangs on (any case).
const PIECES: Dictionary[String, String] = {
	"Face": "head", "Chest": "chest", "Belly": "spine", "Shin": "shin.r", "Stump": "shoulder.l",
}
## The guts were made spilled out beside a body that lies: here they hang down before him, turned about this point of the
## model at rest.
const BELLY_FROM: Vector3 = Vector3(0.0, 1.05, 0.12)
const BELLY_TURN: Vector3 = Vector3(-0.72, 0.0, -1.35)
## KillBody's key for a model that is no player's: its cut pieces are cached apart.
const BODY_KEY: int = -5
## So many pictures until the pose is on his bones and the wrist in its place.
const SETTLES: int = 4
## The prompt's box round the body: nobody walks through him.
const LOOK_SIZE: Vector3 = Vector3(0.62, 1.9, 0.5)
## Blood on the floor under him: offset, radius.
const POOLS: Array[Array] = [[Vector3(0.04, 0.0, 0.06), 0.62], [Vector3(-0.3, 0.0, 0.34), 0.3], [Vector3(0.34, 0.0, -0.22), 0.22]]
## From the middle of his body to a wrist held out to the side (metres).
const REACHES: float = 0.74
const LINK: Vector3 = Vector3(0.016, 0.062, 0.034)
## The chain of a map that has none there yet: from the ceiling to the iron round his wrist; and its bulb.
const BULB: Vector3 = Vector3(0.35, 0.42, 0.55)
const BULB_COLOUR: Color = Color(1.0, 0.8, 0.52)
const BULB_REACH: float = 3.6
const BULB_ENERGY: float = 0.95
const IRON: Color = Color(0.17, 0.12, 0.09)

var body: KillBody
## Every peer: he has been seen (saved with the story).
var was_seen: bool = false
## Host: whether anybody can see him by now (the farmer has gone from the bars). Unset: yes.
var may_be_seen: Callable = Callable()
var _look_in: float = 0.0
var _overlooked: float = 0.0
## Host: who has had that moment (their characters: a peer has another number in the next game).
var _had: Array[int] = []
## The own machine: the lamp that is held lit for it.
var _lamp: LampFlicker
var _still: Node
var _gaze: LookLock
## Where the iron holds his wrist (the parent's space); the chain goes on so far up (0: the map has one).
var iron: Vector3
var _chain: float = 0.0
## Host: how often each player has looked.
var _looks: Dictionary[int, int] = {}
## Host: his clothes are heard no oftener than this (seconds).
const TOUCH_EVERY: float = 0.8
var _quiet_until: float = 0.0


## `wrist`: where the iron holds it (the parent's space), over the floor at `floor_y`; he faces along `yaw`. `chain`: so
## long a chain is made over it and a bulb beside it, none for 0: the map has its own. `aside`: his arm is drawn out to
## the side so far (`KillBody.set_hanging`).
static func create(parent: Node3D, wrist: Vector3, floor_y: float, yaw: float, chain: float = 0.0, aside: float = 0.0) -> ArmanRemains:
	var remains: ArmanRemains = ArmanRemains.new()
	remains.name = "ArmanRemains"
	remains.position = Vector3(wrist.x, floor_y, wrist.z) - Vector3(sin(aside), 0.0, 0.0).rotated(Vector3.UP, yaw + PI) * REACHES
	remains.iron = wrist
	remains.rotation.y = yaw
	remains._chain = chain
	remains.body = KillBody.create_from(ArmanNpc.MODEL, BODY_KEY)
	# The body's forward is its -Z.
	remains.body.rotation.y = PI
	remains.add_child(remains.body)
	# Not `KillBody.remove_part`: our stump replaces its plain red cap.
	remains.body.pose.remove_part(KillPose.ARM_LEFT)
	remains.body.set_hanging(aside)
	remains.body.freeze_clip()
	remains._put_on_dead_texture()
	remains._hang_gore()
	remains._build_look()
	remains._build_chain()
	remains._gaze = LookLock.create(remains)
	parent.add_child(remains)
	remains._hang_there.call_deferred()
	return remains


func _ready() -> void:
	multiplayer.peer_connected.connect(_tell_newcomer)


## Host: whoever joins later reads his name struck out on the board like the others.
func _tell_newcomer(peer: int) -> void:
	if multiplayer.is_server() and was_seen:
		_apply_known.rpc_id(peer, true)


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
		if piece_name == "Belly":
			var turned: Basis = Basis.from_euler(BELLY_TURN)
			place = Transform3D(turned, BELLY_FROM - turned * BELLY_FROM) * place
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
	shape.position = Vector3.UP * LOOK_SIZE.y / 2.0
	spot.add_child(shape)
	add_child(spot)
	var use: Interactable = Graybox.add_interactable(spot, "F2_PROMPT_LOOK_ARMAN")
	use.hand = &"take"
	use.interacted.connect(_on_look)


## Once his bones are where the pose puts them, the wrist goes to its iron; what ran out of him is on the floor.
func _hang_there() -> void:
	for frame: int in SETTLES:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		body.global_position += get_parent_node_3d().to_global(iron) - body.bone_position(&"hand.r")
	for index: int in POOLS.size():
		KillVfx.pool(self, POOLS[index][0] as Vector3, float(POOLS[index][1]), 0.0, 71 + index)


## The iron round his wrist and the links up to the ceiling, each across the one before.
func _build_chain() -> void:
	if _chain <= 0.0:
		return
	var high: float = iron.y - position.y
	FarmThings.drum(self, 0.042, 0.045, Vector3.UP * (high - 0.03), IRON, 8)
	var links: int = ceili(_chain / (LINK.y * 0.8))
	for index: int in links:
		var link: MeshInstance3D = FarmThings.box(self, LINK, Vector3.UP * (high + 0.03 + (index + 0.5) * _chain / links), IRON)
		link.rotation.y = PI / 2.0 * (index % 2) + 0.2
	var bulb: OmniLight3D = OmniLight3D.new()
	bulb.name = "Bulb"
	bulb.light_color = BULB_COLOUR
	bulb.light_energy = BULB_ENERGY
	bulb.omni_range = BULB_REACH
	bulb.light_specular = 0.0
	bulb.position = Vector3.UP * high + BULB
	add_child(bulb)
	FarmThings.drum(self, 0.03, 0.07, bulb.position, BULB_COLOUR, 6).material_override = _glass()


static func _glass() -> StandardMaterial3D:
	var glass: StandardMaterial3D = StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_color = BULB_COLOUR
	return glass


## Host: whether somebody sees him for the first time. Nobody looks past him for long.
func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = SEEN_EVERY
	if was_seen:
		for player: Player in Graybox.players(get_tree()):
			if not _had.has(player.character) and _can_see(player):
				_show_to(player, true)
		return
	if may_be_seen.is_valid() and not bool(may_be_seen.call()):
		return
	var here: Array[Player] = Graybox.players(get_tree()).filter(_can_see)
	if here.is_empty():
		return
	_overlooked += SEEN_EVERY
	for player: Player in here:
		if _looks_at_him(player):
			_be_seen_by(player, false)
			return
	if _overlooked >= DRAWN_AFTER:
		_be_seen_by(here[0], true)


func _be_seen_by(player: Player, draws_eyes: bool) -> void:
	_apply_known.rpc(true)
	for other: Player in Graybox.players(get_tree()):
		if not _had.has(other.character) and _can_see(other):
			_show_to(other, draws_eyes)
	if StressDirector.current != null:
		StressDirector.current.add_stress(player.get_multiplayer_authority(), FRIGHT)
	seen.emit(player)


## Host: the night stands still for this one player, on their machine.
func _show_to(player: Player, draws_eyes: bool) -> void:
	_had.append(player.character)
	moment_given.emit()
	if player.is_multiplayer_authority():
		_stand_still(draws_eyes)
	elif multiplayer.get_peers().has(player.get_multiplayer_authority()):
		_apply_moment.rpc_id(player.get_multiplayer_authority(), draws_eyes)


## Host: who has had that moment (characters), for the save.
func had() -> Array[int]:
	return _had.duplicate()


## Host: as a checkpoint has it. Numbers of a JSON file come back as floats. A save that does not say who has had the moment
## is from before it was kept: whoever knew of him then has had it.
func restore(is_known: bool, had_by: Variant) -> void:
	_apply_known.rpc(is_known)
	_overlooked = 0.0
	_had.clear()
	var listed: Array = had_by as Array if had_by is Array else (range(PlayerRegistry.CHARACTERS.size()) if is_known else [])
	for character: Variant in listed:
		if character is float or character is int:
			_had.append(int(character))


func _can_see(player: Player) -> bool:
	return _is_before_him(player) and _is_in_sight(player)


## Awake, down here with him and near enough.
func _is_before_him(player: Player) -> bool:
	return not player.is_asleep and player.carrier == null and absf(player.global_position.y - global_position.y) < 1.5 \
		and player.global_position.distance_to(global_position) <= SEEN_WITHIN


## Nothing but bars between their eyes and his chest or his head: a pillar hides him from one of the cages.
func _is_in_sight(player: Player) -> bool:
	var eyes: Vector3 = player.view_transform().origin
	return [&"chest", &"head"].any(func(bone: StringName) -> bool: return is_clear(eyes, body.bone_position(bone)))


## The bars of a cage are solid to a ray, but one looks through them.
func is_clear(from: Vector3, to: Vector3) -> bool:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, 1)
	var bars: Array[RID] = []
	for attempt: int in 8:
		ray.exclude = bars
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty():
			return true
		if not String((hit["collider"] as Node).get_path()).to_lower().contains("cage"):
			return false
		bars.append(hit["rid"] as RID)
	return false


func _looks_at_him(player: Player) -> bool:
	var eyes: Transform3D = player.view_transform()
	return (-eyes.basis.z).dot((body.bone_position(&"chest") - eyes.origin).normalized()) >= SEEN_AHEAD


## Every peer: whether he has been seen by now, without a sound (the board strikes his name out by it).
@rpc("authority", "call_local", "reliable")
func _apply_known(is_known: bool) -> void:
	was_seen = is_known


@rpc("authority", "call_remote", "reliable")
func _apply_moment(draws_eyes: bool) -> void:
	_stand_still(draws_eyes)


## The own machine: nothing of the night is heard for a while, and the own eyes may be drawn to him.
func _stand_still(draws_eyes: bool) -> void:
	if draws_eyes:
		_gaze.hold_own(body.bone_position(&"chest") + Vector3.UP * 0.15, DRAWN_FOR, DRAWN_VIEW)
	if is_instance_valid(_still):
		return
	_still = Node.new()
	_still.add_to_group(MusicDirector.QUIET)
	_still.add_to_group(RiversideAmbience.STILL)
	add_child(_still)
	_lamp = _lamp_beside()
	if _lamp != null:
		_lamp.show_lit(true)
		_lamp.hold(true)
	get_tree().create_timer(STILL_SECONDS, false).timeout.connect(_go_on)


func _go_on() -> void:
	if is_instance_valid(_still):
		_still.queue_free()
	if is_instance_valid(_lamp):
		_lamp.let_go()
	_lamp = null


## The broken lamp he hangs by, or null.
func _lamp_beside() -> LampFlicker:
	var found: LampFlicker = null
	var best: float = LAMP_WITHIN
	for node: Node in get_parent().find_children("*", "Light3D", true, false):
		var lamp: LampFlicker = node as LampFlicker
		if lamp != null and lamp.global_position.distance_to(global_position) < best:
			best = lamp.global_position.distance_to(global_position)
			found = lamp
	return found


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
