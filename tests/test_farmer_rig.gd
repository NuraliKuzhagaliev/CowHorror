extends GutTest
## The farmer's clips, his stoop at doorways and under low ceilings, and a collision box that follows the pose.

const MODEL: PackedScene = preload("res://assets/models/farmer/char_farmer.glb")
const DOOR: PackedScene = preload("res://game/interaction/door.tscn")
## A doorframe a little lower than the farmer's standing height of 2.18 m.
const FRAME_HEIGHT: float = 2.05


var _model: Node3D


func _rig_on_model() -> FarmerRig:
	_model = add_child_autofree(MODEL.instantiate() as Node3D)
	var rig: FarmerRig = add_child_autofree(FarmerRig.new())
	rig.setup(_model)
	return rig


func _player_of(model: Node) -> AnimationPlayer:
	return model.find_children("*", "AnimationPlayer", true, false).front() as AnimationPlayer


func _ground() -> void:
	var ground: StaticBody3D = add_child_autofree(StaticBody3D.new())
	ground.collision_layer = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(100.0, 1.0, 100.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5


func test_the_clip_follows_his_speed_and_a_lean_wins() -> void:
	assert_eq(FarmerRig.clip_for(0.0, false), FarmerRig.CLIP_IDLE)
	assert_eq(FarmerRig.clip_for(1.2, false), FarmerRig.CLIP_WALK)
	assert_eq(FarmerRig.clip_for(1.2, true), FarmerRig.CLIP_LEAN)


func test_a_door_straight_ahead_within_range_makes_him_stoop_and_others_do_not() -> void:
	var here: Vector3 = Vector3.ZERO
	var ahead: Vector3 = Vector3.FORWARD
	assert_true(FarmerRig.door_ahead(here, ahead, [Vector3(0.2, 0.0, -1.2)] as Array[Vector3]), "near and ahead")
	assert_false(FarmerRig.door_ahead(here, ahead, [Vector3(0.0, 0.0, -2.5)] as Array[Vector3]), "too far")
	assert_false(FarmerRig.door_ahead(here, ahead, [Vector3(0.0, 0.0, 1.2)] as Array[Vector3]), "behind him")
	assert_false(FarmerRig.door_ahead(here, ahead, [Vector3(1.5, 0.0, -0.3)] as Array[Vector3]), "beside him")
	assert_true(FarmerRig.door_ahead(here, ahead, [Vector3(0.1, 0.0, 0.1)] as Array[Vector3]), "standing in the doorway")


func test_the_model_has_the_three_clips_and_the_idle_loops() -> void:
	var model: Node3D = add_child_autofree(MODEL.instantiate() as Node3D)
	var player: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false).front() as AnimationPlayer
	for clip: StringName in [FarmerRig.CLIP_IDLE, FarmerRig.CLIP_WALK, FarmerRig.CLIP_LEAN]:
		assert_true(player.has_animation(clip), String(clip))
	var rig: FarmerRig = add_child_autofree(FarmerRig.new())
	rig.setup(model)
	assert_eq(player.get_animation(FarmerRig.CLIP_IDLE).loop_mode, Animation.LOOP_LINEAR)
	assert_eq(player.get_animation(FarmerRig.CLIP_WALK).loop_mode, Animation.LOOP_LINEAR)
	assert_eq(player.get_animation(FarmerRig.CLIP_LEAN).loop_mode, Animation.LOOP_NONE)


func test_he_stands_taller_than_a_doorframe_and_his_deepest_stoop_fits_under_it() -> void:
	var rig: FarmerRig = _rig_on_model()
	await wait_physics_frames(2)
	assert_gt(rig.body_height(0.0), FRAME_HEIGHT, "standing he does not fit")
	rig.update(0.0, true)
	_player_of(_model).play(FarmerRig.CLIP_LEAN, 0.0)
	_player_of(_model).seek(1.9, true)
	(_model.find_children("*", "Skeleton3D", true, false).front() as Skeleton3D).force_update_all_bone_transforms()
	assert_lt(rig.body_height(0.0), FRAME_HEIGHT, "at the deepest point of the lean he fits")


func test_the_lean_plays_once_then_he_goes_back_to_idle() -> void:
	var rig: FarmerRig = _rig_on_model()
	rig.update(0.0, true)
	assert_true(rig.is_leaning())
	rig.update(0.0, false)
	assert_true(rig.is_leaning(), "released early, the lean still runs to its end")
	await wait_seconds(3.9)
	rig.update(0.0, false)
	assert_false(rig.is_leaning())
	await wait_frames(2)
	rig.update(0.0, false)
	assert_eq(_player_of(_model).current_animation, FarmerRig.CLIP_IDLE)


func test_he_walks_under_a_low_lintel_by_stooping_and_gets_through() -> void:
	_ground()
	var lintel: StaticBody3D = add_child_autofree(StaticBody3D.new())
	lintel.collision_layer = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(4.0, 0.5, 0.3)
	shape.shape = box
	lintel.add_child(shape)
	lintel.position = Vector3(0.0, FRAME_HEIGHT + 0.25, -2.0)
	var door: Door = DOOR.instantiate() as Door
	door.position = Vector3(-0.5, 0.0, -2.0)
	add_child_autofree(Node3D.new()).add_child(door)
	var farmer: Farmer = Farmer.new()
	farmer.position = Vector3(0.0, 0.05, 0.0)
	add_child_autofree(farmer)
	await wait_physics_frames(3)
	farmer._goal = Vector3(0.0, 0.0, -10.0)
	farmer._patrol_until = 0.0
	var lowest: float = 9.0
	for step: int in 360:
		await wait_physics_frames(1)
		lowest = minf(lowest, (farmer._body_shape.shape as BoxShape3D).size.y)
		if farmer.global_position.z < -3.5:
			break
	assert_lt(farmer.global_position.z, -3.5, "he got through the doorway under the lintel")
	assert_lt(lowest, FRAME_HEIGHT, "the collision box was lower than the frame while he stooped")
