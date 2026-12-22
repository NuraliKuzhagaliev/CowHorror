class_name TreeTakingStage
extends Node3D
## What `TreeTaking` is played with: the thicket and its mist, the friend's camcorder, his torn arm (the right one,
## with the camcorder still in its hand), the blood and the sounds. Everything is built with the level and only shown, moved or played when the scene says so. Cosmetic, the
## same on every peer.

## The right arm (`KillPose.arm_part`): the hand with the camcorder.
const ARM_SIDE: int = 0
## The camcorder lies tipped on its side on the torn arm, its lens turned to where he is dragged.
const CAMERA_ROLL: float = 0.45
const CAMERA_HEIGHT: float = 0.12
## It looks halfway between where he falls and the mist (so high over them): the whole drag is in its picture.
const CAMERA_LOOK_UP: float = 0.6
## The blow flings the arm towards where he falls: it lands this far to the side of the way he is dragged (the side
## without the trunk) and this far behind where he falls, so he is pulled away from the lens into the mist.
const CAMERA_FROM_DRAG: float = 2.5
const CAMERA_BEHIND: float = 2.0
## How long the arm flies, and how high.
const FLIGHT_SECONDS: float = 0.9
const FLIGHT_HEIGHT: float = 1.4
## Stands in for a character index in the cache of cut pieces (`KillBody.create_from`).
const PIECE_KEY: int = -5
const HIT_SOUND: String = "res://assets/audio/sfx/cow/cow_kill_hit_%d.wav"
const BUSHES: Array[String] = ["res://assets/riverside/models/env_bush_a.glb", "res://assets/riverside/models/env_bush_b.glb"]
const BUSH_COUNT: int = 13
## Half the gap in the bushes, on the side of the tree (radians).
const GAP: float = 0.42
const BLOOD: Color = Color(0.34, 0.02, 0.02)
const TRAIL_EVERY: float = 0.9
## The weak light that goes with him once it begins: he and the limb are seen from the road all the way. It lights only
## them (`FigureLight`), the hill stays dark.
const FILL_ENERGY: float = 2.4
const FILL_RANGE: float = 14.0
const FILL_FROM: Vector3 = Vector3(-0.5, 3.2, -2.6)
## His cries carry over the whole field: at the road, 90 m away, they are still clear.
const VOICE_UNIT: float = 24.0
const REACH: float = 300.0
const ANSWER_DB: float = 3.0

var mist: MistBank
## His camcorder with its video light: in his hand, later in the grass with the arm.
var camcorder: ArmanCamcorder
var lamp_on: bool = false

var _scene: TreeTaking
var _pose: TakenPose
var _arm: Node3D
var _fill: OmniLight3D
var _arm_from: Transform3D
## The torn hand's point in the arm's own space (the camcorder sits there).
var _hand_in_arm: Vector3 = Vector3.ZERO
var _shoulder_in_arm: Vector3 = Vector3.ZERO
## Torn off with the arm (at the blow), and where it was then.
var _dropped: bool = false
var _drop_from: Transform3D
var _stains: Array[Texture2D] = []
var _stained: int = 0
var _heights: Dictionary[Vector2i, float] = {}
var _voice: AudioStreamPlayer3D
var _scrape: AudioStreamPlayer3D


static func create(scene: TreeTaking, pose: TakenPose) -> TreeTakingStage:
	var made: TreeTakingStage = TreeTakingStage.new()
	made.name = "Stage"
	made._scene = scene
	made._pose = pose
	scene.add_child(made)
	return made


func _ready() -> void:
	_dress_thicket()
	_build_arm()
	_build_camcorder()
	_build_fill()
	_warm_up()
	for index: int in 3:
		var sample: Decal = KillVfx.pool(self, Vector3.ZERO, 0.5, 0.0, 91 + index)
		_stains.append(sample.texture_albedo)
		sample.free()


# ---- what stays -----------------------------------------------------------------------------------------------------

func tear_arm() -> void:
	var floor_y: float = grounded(_scene.spot).y
	var shoulder: Vector3 = _pose.joint(&"upper_arm.r")
	_pose.remove_part(KillPose.arm_part(ARM_SIDE))
	var away: Vector3 = TreeTaking.flat(_scene.spot - _scene.mouth)
	KillVfx.splash(self, shoulder, away + Vector3.UP * 0.6, 11, 46, 6.0, floor_y)
	KillVfx.splash(self, shoulder, away.cross(Vector3.UP) + Vector3.UP, 12, 24, 4.0, floor_y)
	KillVfx.jet(self, _cap_stump(), Vector3.RIGHT, 13, 5.0, 26.0, 3.2, floor_y)
	_arm_from = Transform3D(Basis(Vector3.UP, 0.4), shoulder)
	leave_remains(true)


func _cap_stump() -> BoneAttachment3D:
	var skeleton: Skeleton3D = _pose.get_skeleton()
	var index: int = _pose.part_bone(KillPose.arm_part(ARM_SIDE))
	var stump: BoneAttachment3D = BoneAttachment3D.new()
	stump.name = "Stump"
	stump.bone_idx = skeleton.get_bone_parent(index)
	skeleton.add_child(stump)
	var cap: MeshInstance3D = _raw_end(1.0)
	cap.position = skeleton.get_bone_rest(index).origin
	stump.add_child(cap)
	return stump


## The torn arm and the pool it lies in: there from the blow on, for good. `fresh`: the pool spreads.
func leave_remains(fresh: bool) -> void:
	_arm.visible = true
	_arm.global_transform = _arm_rest()
	var pool: Decal = KillVfx.pool(self, Vector3.ZERO, 1.05, 2.5 if fresh else 0.0, 7)
	_put(pool, grounded(_scene.spot + TreeTaking.flat(_scene.mouth - _scene.spot) * 0.5))


## The arm lies flat behind the camcorder (never in its picture), the hand under it.
func _arm_rest() -> Transform3D:
	var rest: Transform3D = camera_rest()
	var behind: Vector3 = TreeTaking.flat(rest.basis.z)
	var along: Vector3 = (_shoulder_in_arm - _hand_in_arm).normalized()
	var lying: Basis = Basis(Quaternion(along, behind)) if along.length() > 0.01 else Basis.IDENTITY
	var hand: Vector3 = rest.origin - lying * _hand_in_arm
	return Transform3D(lying, Vector3(hand.x, grounded(hand).y + 0.07, hand.z))


## Where the camcorder lies when it has fallen: beside the tree, on its side, filming the way he is dragged.
func camera_rest() -> Transform3D:
	var falls_at: Vector3 = _scene.run_way[_scene.run_way.size() - 1]
	var drag: Vector3 = TreeTaking.flat(_scene.mouth - falls_at)
	var out: Vector3 = drag.cross(Vector3.UP)
	var is_wrong: bool = out.dot(_scene.trunk - falls_at) > 0.0 if _scene.trunk.is_finite() else out.dot(_scene.spot - falls_at) < 0.0
	if is_wrong:
		out = -out
	var at: Vector3 = grounded(falls_at + out * CAMERA_FROM_DRAG - drag * CAMERA_BEHIND) + Vector3.UP * CAMERA_HEIGHT
	var falls: Vector3 = (grounded(_scene.run_way[_scene.run_way.size() - 1]) + Vector3.UP * CAMERA_LOOK_UP - at).normalized()
	var mist: Vector3 = (grounded(_scene.mouth) + Vector3.UP * CAMERA_LOOK_UP - at).normalized()
	var facing: Transform3D = Transform3D(Basis.IDENTITY, at).looking_at(at + falls + mist, Vector3.UP)
	facing.basis = facing.basis * Basis(Vector3.FORWARD, CAMERA_ROLL)
	return facing


## It flies a short arc and lies; `since` is the time from the blow.
func move_arm(since: float) -> void:
	if since < 0.0 or since > FLIGHT_SECONDS + 0.2:
		return
	var t: float = minf(since / FLIGHT_SECONDS, 1.0)
	var flying: Transform3D = _arm_from.interpolate_with(_arm_rest(), t)
	flying.basis = flying.basis * Basis(Vector3.FORWARD, (1.0 - t) * 9.0)
	flying.origin.y += sin(t * PI) * FLIGHT_HEIGHT
	_arm.global_transform = flying


## Blood on the way he was dragged, as far as `gone` metres.
func stain_to(way: PackedVector3Array, gone: float) -> void:
	while _stained * TRAIL_EVERY < gone:
		var along: float = _stained * TRAIL_EVERY
		var smear: Decal = Decal.new()
		smear.texture_albedo = _stains[_stained % _stains.size()]
		smear.modulate = BLOOD
		smear.albedo_mix = 0.9
		smear.cull_mask = 1
		# Long smears that run into each other, never twice the same width or quite on the line.
		var heading: Vector3 = PathWalker.heading_at(way, along)
		smear.size = Vector3(0.34 + 0.3 * absf(sin(_stained * 2.3)), 0.5, 2.3 + 0.7 * sin(_stained * 1.7))
		smear.rotation.y = PathWalker.yaw_of(heading) + 0.12 * sin(_stained * 3.1)
		add_child(smear)
		_put(smear, grounded(PathWalker.point_at(way, along) + heading.cross(Vector3.UP) * 0.16 * sin(_stained * 1.9)))
		_stained += 1


## A stain laid on sloping ground: a thick box, and nothing drawn from far away, where nobody sees it.
func _put(stain: Decal, at: Vector3) -> void:
	stain.size.y = 0.5
	stain.global_position = at
	stain.distance_fade_enabled = true
	stain.distance_fade_begin = 45.0
	stain.distance_fade_length = 10.0


# ---- the camcorder --------------------------------------------------------------------------------------------------

## Its light on or off. It is in his hand from the start; at the blow it goes with the arm.
func set_lamp(on: bool) -> void:
	lamp_on = on
	camcorder.set_light(on)


## In his hand until the blow, then torn off with the arm: the same short arc into the grass, where it stays.
func move_lamp() -> void:
	if not _scene.is_running or _scene.clock < TreeTaking.HIT_AT:
		return
	if not _dropped:
		_dropped = true
		_drop_from = camcorder.global_transform
		_scene.friend.carry_camera(null)
	var t: float = clampf((_scene.clock - TreeTaking.HIT_AT) / FLIGHT_SECONDS, 0.0, 1.0)
	var flying: Transform3D = _drop_from.interpolate_with(camera_rest(), t)
	flying.basis = flying.basis * Basis(Vector3.RIGHT, (1.0 - t) * 7.0)
	flying.origin.y += sin(t * PI) * FLIGHT_HEIGHT
	camcorder.global_transform = flying


## Where it lies when the scene is over (a peer that comes late, a checkpoint after it).
func rest_lamp() -> void:
	_dropped = true
	_scene.friend.carry_camera(null)
	camcorder.global_transform = camera_rest()


## His camcorder, in his right hand from the start.
func _build_camcorder() -> void:
	camcorder = ArmanCamcorder.new()
	camcorder.name = "Camcorder"
	add_child(camcorder)
	_scene.friend.carry_camera(camcorder)


## One of everything that first appears at the blow is already there, under the ground of the thicket: the graphics card
## prepares it with the level and not in the middle of the scene (it was a freeze of 70 ms).
func _warm_up() -> void:
	var held: Node3D = Node3D.new()
	held.name = "WarmUp"
	add_child(held)
	held.global_position = _scene.mouth + Vector3.DOWN * 1.5
	held.add_child(_raw_end(1.0))
	KillVfx.warm_up(held)
	KillVfx.pool(held, Vector3.ZERO, 0.2, 0.0, 7)


func _build_fill() -> void:
	_fill = OmniLight3D.new()
	_fill.name = "MoonFill"
	_fill.light_color = Color(0.62, 0.72, 0.95)
	_fill.light_specular = 0.0
	FigureLight.limit(_fill)
	_fill.omni_range = FILL_RANGE
	_fill.visible = false
	_fill.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_fill)


## `amount` 0 to 1.
func move_fill(amount: float) -> void:
	if amount > 0.0 and not _fill.visible:
		FigureLight.mark(_scene.friend)
		FigureLight.mark(self)
	_fill.visible = amount > 0.0
	_fill.light_energy = FILL_ENERGY * amount
	_fill.global_position = _scene.friend.global_position + FILL_FROM


# ---- building -------------------------------------------------------------------------------------------------------

func _build_arm() -> void:
	var donor: KillBody = KillBody.create_from(ArmanNpc.MODEL, PIECE_KEY)
	var piece: Array = KillPieces.arm_of(donor, ARM_SIDE)
	donor.free()
	_arm = Node3D.new()
	_arm.name = "TornArm"
	_arm.visible = false
	add_child(_arm)
	if piece.is_empty():
		push_warning("TreeTakingStage: the friend's arm could not be cut out")
		return
	var look: MeshInstance3D = MeshInstance3D.new()
	look.name = "Mesh"
	look.mesh = piece[0] as ArrayMesh
	look.position = -(piece[2] as Vector3)
	_arm.add_child(look)
	var cap: MeshInstance3D = _raw_end(0.9)
	cap.position = (piece[1] as Vector3) - (piece[2] as Vector3)
	_arm.add_child(cap)
	_hand_in_arm = (piece[4] as Vector3) - (piece[2] as Vector3)
	_shoulder_in_arm = (piece[1] as Vector3) - (piece[2] as Vector3)


## The raw flesh where an arm was.
func _raw_end(size: float) -> MeshInstance3D:
	var cap: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = KillBody.STUMP_SIZE * size
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = KillBody.STUMP_COLOR
	box.material = material
	cap.mesh = box
	return cap


## Bushes round a hollow full of mist, with one gap towards the tree.
func _dress_thicket() -> void:
	mist = MistBank.create(6.5, 2.2, 34, 4)
	add_child(mist)
	mist.global_position = _scene.mouth
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 21
	var to_tree: Vector3 = _scene.spot - _scene.mouth
	var gap: float = atan2(to_tree.z, to_tree.x)
	for index: int in BUSH_COUNT:
		var angle: float = gap + lerpf(GAP, TAU - GAP, float(index) / float(BUSH_COUNT - 1))
		var out: float = rng.randf_range(3.4, 6.2)
		var bush: Node3D = (load(BUSHES[index % BUSHES.size()]) as PackedScene).instantiate() as Node3D
		bush.name = "Bush%d" % index
		add_child(bush)
		bush.scale = Vector3.ONE * rng.randf_range(1.1, 1.7)
		bush.rotation.y = rng.randf() * TAU
		bush.global_position = ground_under(_scene.mouth + Vector3(cos(angle), 0.0, sin(angle)) * out) + Vector3.DOWN * 0.1
		PsxMaterial.apply_to(bush)
		WindSway.apply_to(bush)


# ---- the ground -----------------------------------------------------------------------------------------------------

## The ground under a point, asked from the physics (slow: only while building and once at the start).
func ground_under(at: Vector3) -> Vector3:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 8.0, at + Vector3.DOWN * 14.0, 1)
	var skip: Array[RID] = [(_scene.friend.get_node(^"Solid") as AnimatableBody3D).get_rid()]
	for player: Player in Graybox.players(get_tree()):
		skip.append(player.get_rid())
	query.exclude = skip
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	return Vector3(at.x, (hit["position"] as Vector3).y, at.z) if not hit.is_empty() else at


## The heights on a grid of metres over the strip the scene plays on, so nothing has to ask the physics while it runs.
func measure_ground() -> void:
	var box: AABB = AABB(_scene.mouth, Vector3.ZERO).expand(_scene.spot)
	for point: Vector3 in _scene.run_way:
		box = box.expand(point)
	box = box.grow(3.0)
	for x: int in range(floori(box.position.x), ceili(box.end.x) + 1):
		for z: int in range(floori(box.position.z), ceili(box.end.z) + 1):
			_heights[Vector2i(x, z)] = ground_under(Vector3(x, _scene.spot.y, z)).y


## A point put on the ground, from the grid.
func grounded(at: Vector3) -> Vector3:
	var cell: Vector2i = Vector2i(floori(at.x), floori(at.z))
	if not _heights.has(cell) or not _heights.has(cell + Vector2i.ONE):
		return ground_under(at)
	var fx: float = at.x - cell.x
	var near: float = lerpf(_heights[cell], _heights[cell + Vector2i(1, 0)], fx)
	var far: float = lerpf(_heights[cell + Vector2i(0, 1)], _heights[cell + Vector2i.ONE], fx)
	return Vector3(at.x, lerpf(near, far, at.z - cell.y), at.z)


# ---- sound ----------------------------------------------------------------------------------------------------------

## His voice, in the language of the game; it goes where he goes.
func shout(line: String, volume_db: float) -> void:
	if _voice != null and is_instance_valid(_voice):
		_voice.queue_free()
	for locale: String in [TranslationServer.get_locale().left(2), "en"]:
		var path: String = DialogueDirector.VOICE_FOLDER % [locale, line]
		if ResourceLoader.exists(path):
			_voice = play(path, Vector3.ZERO, volume_db, VOICE_UNIT, _scene.friend)
			_voice.position = Vector3.UP * 1.5
			_voice.bus = Settings.BUS_VOICE
			return


## His voice from far off, where nobody sees him any more.
func shout_from(at: Vector3, line: String) -> void:
	for locale: String in [TranslationServer.get_locale().left(2), "en"]:
		var path: String = DialogueDirector.VOICE_FOLDER % [locale, line]
		if ResourceLoader.exists(path):
			play(path, at, ANSWER_DB, VOICE_UNIT).bus = Settings.BUS_VOICE
			return


## In the middle of a word.
func cut_voice() -> void:
	if _voice == null or not is_instance_valid(_voice):
		return
	var cut: Tween = _voice.create_tween()
	cut.tween_property(_voice, ^"volume_db", -60.0, 0.12)
	cut.tween_callback(_voice.queue_free)


func start_scrape() -> void:
	_scrape = play(AiSfx.file("drag"), Vector3.ZERO, 0.0, 8.0, _scene.friend)


func end_sounds() -> void:
	_fill.visible = false
	cut_voice()
	if _scrape != null and is_instance_valid(_scrape):
		_scrape.queue_free()


## A sound at a place, or carried by `on`.
func play(path: String, at: Vector3, volume_db: float, unit: float, on: Node3D = null) -> AudioStreamPlayer3D:
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.stream = load(path) as AudioStream
	speaker.volume_db = volume_db
	speaker.unit_size = unit
	speaker.max_distance = REACH
	speaker.bus = Settings.BUS_SFX
	speaker.finished.connect(speaker.queue_free)
	(on if on != null else self).add_child(speaker)
	if on == null:
		speaker.global_position = at
	speaker.play()
	return speaker
