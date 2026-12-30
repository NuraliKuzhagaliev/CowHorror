extends GutTest
## The hand and the forearm are one arm: no wrist goes past what a wrist can do, whatever is held, reached for or drawn in a
## clip; the roll of a hand is the whole arm's; and the skin of both is moved by the same bones at the joint. Pictures and
## all the numbers: tools/capture_wrist.tscn.

const ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const ITEMS: String = "res://game/items/data"
const MODELS: Array[String] = [
	"res://assets/models/characters/timur_skater/timur_skater.glb", "res://assets/models/characters/p2/char_p2.glb",
	"res://assets/models/characters/p3/char_p3.glb", "res://assets/models/characters/p4/char_p4.glb",
	"res://assets/models/characters/p5/char_p5.glb", "res://assets/models/characters/cashier/char_cashier.glb",
]
const PITCHES: Array[float] = [-1.2, -0.6, 0.0, 0.5, 1.0]
## Rounding, and what the wrist itself may roll (radians).
const SLACK: float = 0.02
const MOST_ROLL: float = deg_to_rad(8.0)
const STEP: float = 1.0 / 60.0

var _pose: InteractionPose
var _model: Node3D
var _solved: int = 0
var _bends: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _elbows: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _uppers: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]


## A model with only the arms' solver on it, stepped by hand.
func _stand(path: String) -> void:
	_model = (load(path) as PackedScene).instantiate() as Node3D
	add_child_autofree(_model)
	var skeleton: Skeleton3D = _model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	skeleton.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	_pose = InteractionPose.new()
	_pose.rig = RigMeasure.from_skeleton(skeleton)
	skeleton.add_child(_pose)
	skeleton.skeleton_updated.connect(_measure)


func _measure() -> void:
	_solved += 1
	var skeleton: Skeleton3D = _pose.get_skeleton()
	for side: int in 2:
		_bends[side] = _pose.rig.wrist_bend(skeleton, side)
		_elbows[side] = skeleton.get_bone_global_pose(_pose.rig.forearm[side]).origin
		_uppers[side] = skeleton.get_bone_global_pose(_pose.rig.upper_arm[side]).basis.get_rotation_quaternion()


## Solved here and now, not at the end of the frame.
func _step() -> void:
	_solved = 0
	_pose.get_skeleton().advance(STEP)
	_pose.get_skeleton().notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)
	if _solved == 0:
		fail_test("the pose was not solved")


func _eyes(pitch: float) -> Transform3D:
	var facing: Basis = _model.global_basis * _pose.rig.canon.inverse()
	var head: Vector3 = _model.global_transform * _pose.rig.to_skeleton(_pose.rig.head_rest + Vector3(0.0, 0.12, -0.1))
	return Transform3D(facing * Basis(Vector3.RIGHT, pitch), head)


func _hold(light: StringName = &"") -> HeldHands:
	var hands: HeldHands = HeldHands.new()
	_pose.hands = hands
	if light != &"":
		var torch: Node3D = (ItemCatalog.data(light).model as PackedScene).instantiate() as Node3D
		add_child_autofree(torch)
		hands.torch = torch
		hands.torch_grip = ItemGrip.make(light, ItemGrip.bounds_of(torch))
		hands.torch_amount = 1.0
	return hands


func _wrong(what: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for side: int in 2:
		if not WristJoint.is_natural(_bends[side], SLACK) or absf(_bends[side].z) > MOST_ROLL:
			out.append("%s, hand %d: %s" % [what, side, (_bends[side] * (180.0 / PI)).round()])
	return out


func test_no_grip_bends_a_wrist_too_far() -> void:
	var things: Array[WorldItem] = []
	for file: String in DirAccess.get_files_at(ITEMS):
		var item: WorldItem = ITEM.instantiate() as WorldItem
		item.data = load(ITEMS.path_join(file.trim_suffix(".remap"))) as ItemData
		add_child_autofree(item)
		item.state = WorldItem.State.HELD
		things.append(item)
	assert_gt(things.size(), 40)
	for path: String in MODELS.slice(0, 5):
		_stand(path)
		var hands: HeldHands = _hold()
		hands.draw = 1.0
		var wrong: PackedStringArray = PackedStringArray()
		for item: WorldItem in things:
			hands.item = item
			hands.grip = item.hold_grip()
			for pitch: float in PITCHES:
				for own: bool in [true, false]:
					hands.is_own = own
					hands.view = _eyes.bind(pitch)
					_step()
					assert_gt(hands.weight[RigMeasure.RIGHT], 0.9, "it is held")
					wrong.append_array(_wrong("%s, look %.1f" % [ItemGrip.kind_of(item.data), pitch]))
		assert_eq(wrong.size(), 0, "%s: %s" % [path.get_file(), ", ".join(wrong.slice(0, 6))])
		_model.free()


func test_no_light_bends_a_wrist_too_far_and_the_arm_never_flips() -> void:
	for path: String in MODELS.slice(0, 5):
		for light: StringName in [ItemCatalog.FLASHLIGHT, ItemCatalog.FLASHLIGHT_YELLOW, ItemCatalog.FLASHLIGHT_ARMY, ItemCatalog.PHONE]:
			_stand(path)
			var hands: HeldHands = _hold(light)
			var wrong: PackedStringArray = PackedStringArray()
			var elbow: Vector3 = Vector3.INF
			var upper: Quaternion = Quaternion.IDENTITY
			var jump: float = 0.0
			var turn: float = 0.0
			for step: int in 121:
				hands.view = _eyes.bind(lerpf(-1.2, 1.2, step / 120.0))
				_step()
				wrong.append_array(_wrong(light))
				if step > 0:
					jump = maxf(jump, elbow.distance_to(_elbows[RigMeasure.LEFT]))
					turn = maxf(turn, upper.angle_to(_uppers[RigMeasure.LEFT]))
				elbow = _elbows[RigMeasure.LEFT]
				upper = _uppers[RigMeasure.LEFT]
			assert_eq(wrong.size(), 0, "%s: %s" % [path.get_file(), ", ".join(wrong.slice(0, 4))])
			assert_lt(jump, 0.03, "%s, %s: the elbow goes smoothly" % [path.get_file(), light])
			assert_lt(rad_to_deg(turn), 12.0, "%s, %s: the upper arm does not flip" % [path.get_file(), light])
			_model.free()


## A door, a shelf, a bar: the palm is asked for any way round, anywhere before the body.
func test_a_hand_laid_on_anything_stays_a_hand() -> void:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 4
	for path: String in MODELS.slice(0, 5):
		_stand(path)
		var wrong: PackedStringArray = PackedStringArray()
		for step: int in 200:
			for side: int in 2:
				var grip: HandGrip = HandGrip.new()
				grip.normal = Vector3(random.randfn(), random.randfn(), random.randfn()).normalized()
				grip.thumb = grip.normal.cross(Vector3(random.randfn(), random.randfn(), random.randfn())).normalized()
				var at: Vector3 = _pose.rig.shoulder_rest[side] + Vector3(random.randf_range(-0.2, 0.2), random.randf_range(-0.5, 0.3), random.randf_range(-0.5, -0.2))
				_pose.targets.put_hand(side, at, Basis.IDENTITY, grip)
			_step()
			for side: int in 2:
				if not WristJoint.is_natural(_bends[side], SLACK):
					wrong.append(str((_bends[side] * (180.0 / PI)).round()))
		assert_eq(wrong.size(), 0, "%s: %s" % [path.get_file(), ", ".join(wrong.slice(0, 4))])
		_model.free()


func test_the_palm_stays_where_it_was_asked_for() -> void:
	_stand(MODELS[1])
	var grip: HandGrip = HandGrip.of(&"bike_bar", RigMeasure.RIGHT)
	var at: Vector3 = _pose.rig.shoulder_rest[RigMeasure.RIGHT] + Vector3(0.05, -0.25, -0.35)
	_pose.targets.put_hand(RigMeasure.RIGHT, at, Basis.IDENTITY, grip)
	_step()
	assert_lt(_pose.hand_position[RigMeasure.RIGHT].distance_to(at), 0.015, "the elbow goes round, the palm does not")


func test_no_clip_bends_a_wrist_too_far() -> void:
	for path: String in MODELS.slice(0, 5):
		_stand(path)
		var player: AnimationPlayer = _model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		var wrong: PackedStringArray = PackedStringArray()
		for clip: StringName in player.get_animation_list():
			player.play(clip)
			for step: int in 12:
				player.seek(player.get_animation(clip).length * step / 12.0, true)
				_step()
				for side: int in 2:
					if not WristJoint.is_natural(_bends[side], SLACK):
						wrong.append("%s %s" % [clip, (_bends[side] * (180.0 / PI)).round()])
		assert_eq(wrong.size(), 0, "%s: %s" % [path.get_file(), ", ".join(wrong.slice(0, 4))])
		_model.free()


func test_the_roll_is_the_arms_not_the_wrists() -> void:
	_stand(MODELS[1])
	var rig: RigMeasure = _pose.rig
	var skeleton: Skeleton3D = _pose.get_skeleton()
	var side: int = RigMeasure.RIGHT
	var axis: Vector3 = rig.wrist_vec[side].normalized()
	skeleton.set_bone_pose_rotation(rig.hand[side], Quaternion(axis, 1.2) * skeleton.get_bone_pose_rotation(rig.hand[side]))
	var before: Transform3D = skeleton.get_bone_global_pose(rig.hand[side])
	rig.share_roll(skeleton, side)
	var after: Transform3D = skeleton.get_bone_global_pose(rig.hand[side])
	assert_lt(before.origin.distance_to(after.origin), 0.001, "the hand stays where it is")
	assert_lt(before.basis.get_rotation_quaternion().angle_to(after.basis.get_rotation_quaternion()), 0.01, "and as it is")
	assert_lt(absf(rig.wrist_bend(skeleton, side).z), MOST_ROLL)


## Both skins, the arm's and the hand's, go over from the forearm to the hand together; nothing at the joint belongs to the
## forearm alone, as when the hand was a separate piece in the end of a pipe.
func test_the_skin_of_hand_and_forearm_moves_together() -> void:
	for path: String in MODELS:
		_stand(path)
		var skeleton: Skeleton3D = _pose.get_skeleton()
		for side: int in 2:
			assert_gt(_pose.rig.forearm_twist[side], -1, "%s has the twist bone" % path.get_file())
			var wrist: Transform3D = skeleton.get_bone_global_rest(_pose.rig.hand[side])
			var shared: Dictionary[String, int] = {}
			for node: Node in _model.find_children("*", "MeshInstance3D", true, false):
				var solid: MeshInstance3D = node as MeshInstance3D
				if HumanRig.is_head_mesh(solid.name) or solid.skin == null:
					continue
				for surface: int in solid.mesh.get_surface_count():
					var kind: String = "hand" if solid.mesh.surface_get_material(surface).resource_name == "mat_hand" else "arm"
					shared[kind] = shared.get(kind, 0) + _shared_at(solid, surface, wrist, _pose.rig, side)
			assert_gt(shared.get("hand", 0), 8, "%s, hand %d: the hand's skin bends over the joint" % [path.get_file(), side])
			assert_gt(shared.get("arm", 0), 5, "%s, hand %d: so does the arm's" % [path.get_file(), side])
		_model.free()


## A bare arm and its hand end and begin in the very same points, lit and moved alike: no ledge, no line of light, no gap.
func test_a_bare_arm_and_its_hand_meet_in_the_same_points() -> void:
	var bare: Dictionary[int, Array] = {0: [RigMeasure.RIGHT], 1: [RigMeasure.LEFT, RigMeasure.RIGHT], 2: [RigMeasure.LEFT]}
	for index: int in bare:
		_stand(MODELS[index])
		for side: int in bare[index]:
			var wrist: Transform3D = _pose.get_skeleton().get_bone_global_rest(_pose.rig.hand[side])
			var hand: Dictionary[Vector3i, Array] = _skin_at(wrist, true)
			var arm: Dictionary[Vector3i, Array] = _skin_at(wrist, false)
			var met: int = 0
			for place: Vector3i in arm:
				if not hand.has(place):
					continue
				met += 1
				assert_lt(rad_to_deg((arm[place][0] as Vector3).angle_to(hand[place][0])), 1.0, "lit alike")
				assert_almost_eq(float(arm[place][1]), float(hand[place][1]), 0.01, "moved alike")
			assert_gt(met, 6, "%s, hand %d: they share the ring of the wrist" % [MODELS[index].get_file(), side])
			assert_eq(_strays(arm, hand, wrist, side), 0, "%s, hand %d: no point of the arm's end stands beside the hand" % [MODELS[index].get_file(), side])
		_model.free()


## The points near a wrist of the hand's skin or of the arm's: place (a tenth of a millimetre) -> normal, the hand bone's share.
func _skin_at(wrist: Transform3D, of_hand: bool) -> Dictionary[Vector3i, Array]:
	var out: Dictionary[Vector3i, Array] = {}
	for node: Node in _model.find_children("*", "MeshInstance3D", true, false):
		var solid: MeshInstance3D = node as MeshInstance3D
		if HumanRig.is_head_mesh(solid.name) or solid.skin == null:
			continue
		for surface: int in solid.mesh.get_surface_count():
			if (solid.mesh.surface_get_material(surface).resource_name == "mat_hand") != of_hand:
				continue
			var arrays: Array = solid.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var per: int = bones.size() / points.size()
			for index: int in points.size():
				if points[index].distance_to(wrist.origin) > 0.035:
					continue
				var share: float = 0.0
				for slot: int in per:
					if String(solid.skin.get_bind_name(bones[index * per + slot])).begins_with("hand."):
						share += weights[index * per + slot]
				out[Vector3i((points[index] * 10000.0).round())] = [(arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)[index], share]
	return out


## How many of the arm's points at its very end the hand does not have.
func _strays(arm: Dictionary[Vector3i, Array], hand: Dictionary[Vector3i, Array], wrist: Transform3D, side: int) -> int:
	var along: Vector3 = (wrist.basis * _pose.rig.finger_dir[side]).normalized()
	var end: float = -INF
	for place: Vector3i in arm:
		end = maxf(end, (Vector3(place) / 10000.0 - wrist.origin).dot(along))
	var count: int = 0
	for place: Vector3i in arm:
		if (Vector3(place) / 10000.0 - wrist.origin).dot(along) > end - 0.0005 and not hand.has(place):
			count += 1
	return count


## How many points near the joint are moved by the hand and the forearm's end together.
func _shared_at(solid: MeshInstance3D, surface: int, wrist: Transform3D, rig: RigMeasure, side: int) -> int:
	var arrays: Array = solid.mesh.surface_get_arrays(surface)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var per: int = bones.size() / points.size()
	var skeleton: Skeleton3D = _pose.get_skeleton()
	var count: int = 0
	for index: int in points.size():
		if points[index].distance_to(wrist.origin) > 0.06:
			continue
		var found: Vector2 = Vector2.ZERO
		for slot: int in per:
			var bind: int = bones[index * per + slot]
			var bone: int = skeleton.find_bone(solid.skin.get_bind_name(bind)) if solid.skin.get_bind_bone(bind) < 0 else solid.skin.get_bind_bone(bind)
			if bone == rig.hand[side]:
				found.x += weights[index * per + slot]
			elif bone == rig.forearm_twist[side]:
				found.y += weights[index * per + slot]
		if found.x > 0.05 and found.y > 0.05:
			count += 1
	return count
