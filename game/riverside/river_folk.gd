class_name RiverFolk
extends Node3D
## People by the river in the evening: two fishermen down at the water, and a man who comes towards them on the walkway and
## looks after whoever tears past him. Nobody of them speaks and nobody has to be spoken to. Each is
## Arman's body in other clothes under a cap and behind a beard. The host says when the walker sets off, where he is and whom he
## stands still for; every peer walks him there by itself between two of its words.

const COAT: Array[Color] = [Color(0.3, 0.33, 0.28), Color(0.26, 0.28, 0.36), Color(0.4, 0.35, 0.3)]
const CAP: Color = Color(0.13, 0.13, 0.14)
const BEARD: Array[Color] = [Color(0.34, 0.33, 0.32), Color(0.16, 0.12, 0.09), Color(0.5, 0.49, 0.47)]
const SEEN_FROM: float = 90.0
## The fishermen stand here (world x and z, the ground is looked for), and look at the river.
const FISH_AT: Array[Vector2] = [Vector2(-18.6, 279.5), Vector2(-17.6, 266.5)]
const FISH_WAY: Vector3 = Vector3(1.0, 0.0, -0.18)
## The rod lies on a forked stick beside them; they sit on a stool this high and watch the float.
const ROD: float = 3.4
const ROD_UP: float = 0.34
const ROD_FROM: Vector3 = Vector3(-0.42, 0.22, 0.35)
const STICK: float = 0.55
const STOOL: Vector3 = Vector3(0.36, 0.4, 0.32)
const SIT_DOWN: float = 0.42
const BENT: Array[float] = [0.42, 0.3]
const HANGS: Array[float] = [-0.32, -0.12]
const WATER: float = -4.12
const REEL_EVERY: Vector2 = Vector2(7.0, 15.0)
## The walker: along the bike path but this much to the right of it, from here to there (metres of the first way), so fast.
const ASIDE: float = 3.5
const FROM: float = 128.0
const TO: float = 6.0
const PACE: float = 1.25
const SETS_OFF_WITHIN: float = 115.0
## Somebody who passes him this near at this speed is looked after for so long (metres, m/s, seconds).
const NEAR: float = 6.5
const FAST: float = 5.0
const LOOKS_FOR: float = 2.2
const TURNS: float = 5.0
## The host says where he is this often (seconds). Somebody else's copy of him goes faster or slower by so much for each metre
## it is off (1/s), never faster than this (m/s); this far off it is put there at once (metres).
const TELLS_EVERY: float = 1.5
const PULL: float = 0.8
const HURRIES_AT: float = 2.6
const LOST: float = 8.0

var walker: Node3D
var fishermen: Array[Node3D] = []
## Every peer: his metre of the way, he is under way, he stands and looks after somebody.
var along: float = FROM
var is_walking: bool = false
var is_standing: bool = false

var _way: PackedVector3Array
var _legs: AnimationPlayer
## Everybody but the host: where the host has him by now.
var _told: float = FROM
var _tells_in: float = TELLS_EVERY
var _looks_left: float = 0.0
var _looks_at: Node3D
var _floats: Array[Node3D] = []
var _reel_in: float = 5.0
var _ground_in: float = 0.0
var _clock: float = 0.0
var _is_placed: bool = false


static func create(level: Node3D) -> RiverFolk:
	var made: RiverFolk = RiverFolk.new()
	# Named before it is added: it has RPCs.
	made.name = "RiverFolk"
	level.add_child(made)
	return made


func _ready() -> void:
	_way = RiversideKit.ROUTE
	for index: int in FISH_AT.size():
		var man: Node3D = _person(COAT[index], BEARD[index], &"idle")
		man.name = "Fisherman%d" % index
		_seat(man, index)
		man.position = Vector3(FISH_AT[index].x, -3.0, FISH_AT[index].y)
		man.rotation.y = atan2(FISH_WAY.x, FISH_WAY.z)
		_give_a_rod(man)
		fishermen.append(man)
	walker = _person(COAT[2], BEARD[2], &"walk")
	walker.name = "Walker"
	_legs = walker.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	_legs.speed_scale = 0.0
	_make_solid(walker)
	_put_the_walker(0.0)
	multiplayer.peer_connected.connect(func(peer: int) -> void:
		if multiplayer.is_server() and is_walking:
			_apply_walk.rpc_id(peer, along)
			_apply_place.rpc_id(peer, along, is_standing, _looked_at()))


func set_shown(on: bool) -> void:
	visible = on
	process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


func _person(coat: Color, beard: Color, clip: StringName) -> Node3D:
	var holder: Node3D = Node3D.new()
	add_child(holder)
	var model: Node3D = ArmanNpc.MODEL.instantiate() as Node3D
	HumanRig.prepare(model)
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		mesh.visibility_range_end = SEEN_FROM
		if HumanRig.is_head_mesh(mesh.name):
			continue
		for surface: int in mesh.mesh.get_surface_count():
			var paint: StandardMaterial3D = mesh.get_active_material(surface) as StandardMaterial3D
			if paint != null and paint.resource_name != "mat_hand":
				paint.albedo_color = coat
	holder.add_child(model)
	PsxMaterial.apply_to(model)
	_put_a_cap_on(model, beard)
	var animation: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	HumanRig.set_loops(animation)
	animation.play(clip)
	animation.seek(randf() * 2.0)
	return holder


## A flat cap: a grown man, not one of the four.
static func _put_a_cap_on(model: Node3D, beard: Color) -> void:
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = CAP
	paint.roughness = 1.0
	var crown: CylinderMesh = CylinderMesh.new()
	crown.top_radius = 0.098
	crown.bottom_radius = 0.122
	crown.height = 0.085
	crown.radial_segments = 8
	crown.rings = 1
	crown.material = paint
	var peak: BoxMesh = BoxMesh.new()
	peak.size = Vector3(0.15, 0.014, 0.1)
	peak.material = paint
	var hair: StandardMaterial3D = paint.duplicate() as StandardMaterial3D
	hair.albedo_color = beard
	var chin: BoxMesh = BoxMesh.new()
	chin.size = Vector3(0.125, 0.085, 0.09)
	chin.material = hair
	var hangs_on: BoneAttachment3D = BoneAttachment3D.new()
	hangs_on.name = "CapBone"
	skeleton.add_child(hangs_on)
	hangs_on.bone_name = String(HumanRig.HEAD_BONE)
	var rest: Transform3D = skeleton.get_bone_global_rest(skeleton.find_bone(HumanRig.HEAD_BONE))
	for part: Array in [[crown, Vector3(0.0, 0.215, -0.005)], [peak, Vector3(0.0, 0.18, 0.135)], [chin, Vector3(0.0, 0.015, 0.075)]]:
		var piece: MeshInstance3D = MeshInstance3D.new()
		piece.mesh = part[0] as Mesh
		piece.visibility_range_end = SEEN_FROM
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hangs_on.add_child(piece)
		piece.transform = Transform3D(rest.basis.inverse(), rest.basis.inverse() * (part[1] as Vector3))


static func _make_solid(man: Node3D) -> void:
	var body: AnimatableBody3D = AnimatableBody3D.new()
	body.name = "Solid"
	body.sync_to_physics = false
	body.collision_mask = 0
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.26
	capsule.height = 1.75
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = capsule.height / 2.0
	body.add_child(shape)
	man.add_child(body)


## Down on his stool, the hands on the knees, a bucket beside him.
func _seat(man: Node3D, index: int) -> void:
	var model: Node3D = man.get_child(0) as Node3D
	model.position.y = -SIT_DOWN
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var pose: SlumpedPose = SlumpedPose.new()
	pose.name = "SlumpedPose"
	pose.bent = BENT[index]
	pose.hangs = HANGS[index]
	skeleton.add_child(pose)
	pose.setup(skeleton, true)
	var canvas: StandardMaterial3D = StandardMaterial3D.new()
	canvas.albedo_color = Color(0.2, 0.24, 0.17)
	canvas.roughness = 1.0
	var stool: BoxMesh = BoxMesh.new()
	stool.size = STOOL
	stool.material = canvas
	_piece(man, stool, Vector3(0.0, STOOL.y * 0.5, -0.08))
	var tin: StandardMaterial3D = StandardMaterial3D.new()
	tin.albedo_color = Color(0.42, 0.44, 0.46)
	tin.roughness = 0.6
	var bucket: CylinderMesh = CylinderMesh.new()
	bucket.top_radius = 0.15
	bucket.bottom_radius = 0.11
	bucket.height = 0.27
	bucket.radial_segments = 8
	bucket.rings = 1
	bucket.material = tin
	_piece(man, bucket, Vector3(0.52, 0.135, 0.12))


func _piece(man: Node3D, mesh: Mesh, at: Vector3) -> void:
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.mesh = mesh
	piece.position = at
	piece.visibility_range_end = SEEN_FROM
	man.add_child(piece)


## A long rod out over the water, the line and the float at its end.
func _give_a_rod(man: Node3D) -> void:
	var wood: StandardMaterial3D = StandardMaterial3D.new()
	wood.albedo_color = Color(0.36, 0.27, 0.15)
	var pole: CylinderMesh = CylinderMesh.new()
	pole.top_radius = 0.006
	pole.bottom_radius = 0.016
	pole.height = ROD
	pole.radial_segments = 5
	pole.rings = 1
	pole.material = wood
	var rod: MeshInstance3D = MeshInstance3D.new()
	rod.name = "Rod"
	rod.mesh = pole
	rod.visibility_range_end = SEEN_FROM
	var ahead: Vector3 = Vector3(0.0, sin(ROD_UP), cos(ROD_UP))
	var side: Vector3 = Vector3.RIGHT
	rod.transform = Transform3D(Basis(side, ahead, side.cross(ahead)), ROD_FROM + ahead * ROD * 0.5)
	var stick: BoxMesh = BoxMesh.new()
	stick.size = Vector3(0.03, STICK, 0.03)
	stick.material = wood
	_piece(man, stick, ROD_FROM + Vector3(0.0, STICK * 0.5 - ROD_FROM.y + 0.02, 0.62))
	man.add_child(rod)
	var buoy: SphereMesh = SphereMesh.new()
	buoy.radius = 0.055
	buoy.height = 0.13
	buoy.radial_segments = 6
	buoy.rings = 4
	var red: StandardMaterial3D = StandardMaterial3D.new()
	red.albedo_color = Color(0.75, 0.13, 0.08)
	red.emission_enabled = true
	red.emission = Color(0.4, 0.05, 0.03)
	buoy.material = red
	var float_: MeshInstance3D = MeshInstance3D.new()
	float_.name = "Float"
	float_.mesh = buoy
	float_.visibility_range_end = SEEN_FROM
	man.add_child(float_)
	_floats.append(float_)
	var line: MeshInstance3D = MeshInstance3D.new()
	line.name = "Line"
	var thread: BoxMesh = BoxMesh.new()
	thread.size = Vector3(0.008, 1.0, 0.008)
	var pale: StandardMaterial3D = StandardMaterial3D.new()
	pale.albedo_color = Color(0.7, 0.7, 0.68)
	thread.material = pale
	line.mesh = thread
	line.visibility_range_end = SEEN_FROM * 0.5
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	man.add_child(line)


## On the ground, as soon as there is one to ask; the line hangs from the tip of the rod to the water.
func _place_the_fishermen() -> void:
	_is_placed = true
	for man: Node3D in fishermen:
		var ground: float = RoadFriend.floor_height(get_world_3d(), Vector3(man.global_position.x, 0.0, man.global_position.z), 4.0, 8.0)
		if is_nan(ground):
			_is_placed = false
			continue
		man.global_position.y = ground
		var rod: Node3D = man.get_node(^"Rod") as Node3D
		var tip: Vector3 = rod.transform * (Vector3.UP * ROD * 0.5)
		var water: float = man.to_local(Vector3(man.global_position.x, WATER, man.global_position.z)).y
		(man.get_node(^"Float") as Node3D).position = Vector3(tip.x, water, tip.z + 0.25)
		var line: Node3D = man.get_node(^"Line") as Node3D
		var down: Vector3 = Vector3(tip.x, water, tip.z + 0.25) - tip
		line.position = tip + down * 0.5
		line.basis = Basis(Quaternion(Vector3.UP, -down.normalized())) * Basis.from_scale(Vector3(1.0, down.length(), 1.0))


func _physics_process(delta: float) -> void:
	if not _is_placed:
		_place_the_fishermen()
	if multiplayer.is_server() and not is_walking and along >= FROM:
		for player: Player in Graybox.players(get_tree()):
			if FROM - RideLead.progress(_way, player.global_position) < SETS_OFF_WITHIN and player.global_position.z < _way[0].z:
				_apply_walk.rpc(along)
				break
	_ground_in -= delta
	if is_walking:
		_walk(delta)


@rpc("authority", "call_local", "reliable")
func _apply_walk(from: float) -> void:
	along = clampf(from, TO, FROM) if is_finite(from) else FROM
	_told = along
	is_walking = true


## Where the host has him, whether he stands there, and for which driver (0: they are off their bike by now).
@rpc("authority", "call_remote", "reliable")
func _apply_place(at: float, stands: bool, looks_at: int) -> void:
	if not is_finite(at):
		return
	_told = clampf(at, TO, FROM)
	if absf(along - _told) > LOST:
		along = _told
	is_walking = along > TO
	is_standing = stands
	if looks_at != 0:
		_looks_at = Vehicle.of_peer(looks_at, get_tree())


## Host: the driver he stands still for.
func _looked_at() -> int:
	return (_looks_at as Vehicle).driver() if is_standing and is_instance_valid(_looks_at) else 0


func _walk(delta: float) -> void:
	var pace: float = _lead_him(delta) if multiplayer.is_server() else _follow_the_host(delta)
	along = maxf(along - pace * delta, TO)
	is_walking = along > TO
	_legs.speed_scale = move_toward(_legs.speed_scale, HumanRig.pace(&"walk", pace) if is_walking and pace > 0.05 else 0.0, delta * 4.0)
	_put_the_walker(delta)


## Host: how fast he goes now; the others are told now and then, and at once when he stops or goes on.
func _lead_him(delta: float) -> float:
	var stood: bool = is_standing
	_looks_left = maxf(_looks_left - delta, 0.0)
	if _looks_left <= 0.0:
		_look_for_riders()
	is_standing = _looks_left > 0.0
	_tells_in -= delta
	if is_standing != stood or _tells_in <= 0.0:
		_tells_in = TELLS_EVERY
		_apply_place.rpc(along, is_standing, _looked_at())
	return 0.0 if is_standing else PACE


## Everybody else: a little faster or slower than he goes there, until he is where the host has him. He never walks back.
func _follow_the_host(delta: float) -> float:
	var there: float = 0.0 if is_standing else PACE
	_told = maxf(_told - there * delta, TO)
	return clampf(there + (along - _told) * PULL, 0.0, HURRIES_AT)


func _look_for_riders() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		var bike: Vehicle = node as Vehicle
		if bike != null and bike != _looks_at and bike.driver() != 0 and absf(bike.speed) >= FAST and bike.global_position.distance_to(walker.global_position) < NEAR:
			_looks_at = bike
			_looks_left = LOOKS_FOR
			return


func _put_the_walker(delta: float) -> void:
	var heading: Vector3 = PathWalker.heading_at(_way, along)
	var at: Vector3 = PathWalker.point_at(_way, along) + heading.cross(Vector3.UP).normalized() * ASIDE
	var ground: float = walker.global_position.y
	if _ground_in <= 0.0:
		_ground_in = 0.15
		var found: float = RoadFriend.floor_height(get_world_3d(), at, 1.0, 2.0)
		ground = at.y if is_nan(found) else found
	walker.global_position = Vector3(at.x, move_toward(walker.global_position.y, ground, maxf(delta, 0.0) * 2.0) if delta > 0.0 else at.y, at.z)
	var facing: Vector3 = -heading
	if is_standing and is_instance_valid(_looks_at):
		facing = _looks_at.global_position - walker.global_position
	var yaw: float = atan2(facing.x, facing.z)
	walker.rotation.y = yaw if delta <= 0.0 else rotate_toward(walker.rotation.y, yaw, TURNS * delta)


func _process(delta: float) -> void:
	_clock += delta
	for index: int in _floats.size():
		_floats[index].position.y += sin(_clock * 1.7 + index * 2.0) * 0.012 * delta * 6.0
	_reel_in -= delta
	if _reel_in <= 0.0:
		_reel_in = randf_range(REEL_EVERY.x, REEL_EVERY.y)
		var man: Node3D = fishermen.pick_random()
		var speaker: AudioStreamPlayer3D = AiSfx.play_at(self, "rod_reel", man.global_position + Vector3.UP, 0.0, 40.0)
		if speaker != null:
			speaker.unit_size = 9.0
